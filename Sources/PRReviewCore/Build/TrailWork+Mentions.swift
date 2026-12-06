//  WHAT: Mentions, all literal: a final path as a whole token (or a unique basename), a line link that lands in a final
//        hunk, a commit's hex prefix, a backticked symbol found as a whole word in final hunks, and a quoted line found
//        verbatim in one. Each match on a file adds one evidence item to it; a step whose text matched carries it.

import Foundation

extension TrailWork {
    /// One text the mentions are read in.
    struct Scanned {
        var text: String
        var source: PRSource
        var step: Int?
        var by: String?
        var at: String?
    }

    func scannedTexts() -> [Scanned] {
        var out: [Scanned] = []
        for (index, draft) in steps.enumerated() {
            let id = index + 1
            switch draft.kind {
            case .opened, .body, .commit, .mergeIn, .review, .comment:
                if let said = draft.said { out.append(Scanned(text: said, source: draft.source, step: id, by: draft.by, at: draft.at)) }
            case .title:
                for text in [draft.was, draft.said].compactMap({ $0 }) {
                    out.append(Scanned(text: text, source: PRSource(kind: .title, ref: draft.source.ref), step: id, by: draft.by, at: draft.at))
                }
            default: break
            }
            if draft.kind == .opened {
                for issue in draft.closes ?? [] where !(issue.said ?? "").isEmpty {
                    out.append(Scanned(text: issue.said ?? "", source: PRSource(kind: .issue, ref: "#\(issue.number)", url: issue.url), step: nil))
                }
            }
        }
        if let title = gathered.pull.title { out.append(Scanned(text: title, source: PRSource(kind: .title, ref: "title", url: pullURL), step: 1)) }
        for comment in gathered.reviewComments {
            out.append(Scanned(text: comment.body ?? "", source: PRSource(kind: .threadComment, ref: String(comment.id), url: comment.htmlUrl),
                               step: comment.reviewId.flatMap(step(ofReview:)), by: comment.user?.login, at: comment.createdAt))
        }
        return out
    }

    func scanMentions() {
        guard let final = layer.final else { return }
        let paths = final.files.map(\.path)
        let basenames = Dictionary(grouping: paths, by: { ($0 as NSString).lastPathComponent })
        let pr = prCommits
        let cited = Array(layer.cited.keys)
        var hunkLines: [(id: Int, path: String, changed: [String], all: [String])] = []
        for (f, file) in final.files.enumerated() where f < finalHunks.count {
            for (h, hunk) in file.hunks.enumerated() {
                let lines = hunk.lines
                hunkLines.append((finalHunks[f][h], file.path, lines.filter { $0.mark != .context }.map(\.text), lines.map(\.text)))
            }
        }
        for scanned in scannedTexts() {
            var fenced = false
            for raw in TextDiff.lf(scanned.text).split(separator: "\n", omittingEmptySubsequences: false) {
                let line = String(raw)
                let quote = String(line.prefix(240))
                if line.trimmingCharacters(in: .whitespaces).hasPrefix("```") { fenced.toggle(); continue }
                func evidence(_ path: String) -> Int {
                    let item = EvidenceDraft(step: scanned.step, by: scanned.by, at: scanned.at, source: scanned.source, quote: quote)
                    var list = fileEvidence[path] ?? []
                    if let at = list.firstIndex(of: item) { return at + 1 }
                    list.append(item)
                    fileEvidence[path] = list
                    return list.count
                }
                func mention(_ value: PRMention) {
                    guard let step = scanned.step else { return }
                    var list = mentions[step] ?? []
                    if !list.contains(value) { list.append(value) }
                    mentions[step] = list
                }
                // Paths.
                for token in Self.tokens(line) {
                    var hit: String?
                    if paths.contains(token) { hit = token }
                    else if token.count >= 5, token.contains("."), let named = basenames[token], named.count == 1 { hit = named[0] }
                    guard let path = hit else { continue }
                    let said = PRSaid(evidence: evidence(path), match: .path, text: token)
                    if !(fileSaid[path] ?? []).contains(said) { fileSaid[path, default: []].append(said) }
                    mention(PRMention(match: .path, text: token, path: path))
                }
                // Line links.
                for (path, hunk, text) in lineLinks(line, paths: paths, pr: pr) {
                    let said = PRSaid(evidence: evidence(path), match: .line, text: text)
                    if !(hunkSaid[hunk] ?? []).contains(said) { hunkSaid[hunk, default: []].append(said) }
                    mention(PRMention(match: .line, text: text, path: path, hunk: hunk))
                }
                // Commits.
                for word in Self.matches(#"(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])"#, in: line) where word.contains(where: { !$0.isNumber }) {
                    if let sha = pr.first(where: { $0.hasPrefix(word) }) {
                        if scanned.source.ref != sha { mention(PRMention(match: .commit, text: word, step: step(ofCommit: sha))) }
                    } else if cited.contains(where: { $0.hasPrefix(word) }) {
                        mention(PRMention(match: .commit, text: word))
                    }
                }
                // Symbols.
                for span in Self.matches(#"`([^`]+)`"#, in: line).map({ String($0.dropFirst().dropLast()) })
                    where span.range(of: #"^[A-Za-z_][A-Za-z0-9_.:]{2,}$"#, options: .regularExpression) != nil {
                    let hits = hunkLines.filter { entry in entry.changed.contains { Self.word(span, in: $0) } }
                    for entry in hits {
                        let said = PRSaid(evidence: evidence(entry.path), match: .symbol, text: span, spread: hits.count)
                        if !(hunkSaid[entry.id] ?? []).contains(said) { hunkSaid[entry.id, default: []].append(said) }
                    }
                    if let first = hits.first { mention(PRMention(match: .symbol, text: span, path: first.path, hunk: first.id, spread: hits.count)) }
                }
                // Quotes.
                let quoted: String? = fenced ? line : (line.hasPrefix(">") ? String(line.dropFirst(line.hasPrefix("> ") ? 2 : 1)) : nil)
                if let quoted {
                    let trimmed = quoted.trimmingCharacters(in: .whitespaces)
                    if trimmed.filter({ !$0.isWhitespace }).count >= 20 {
                        for entry in hunkLines where entry.all.contains(where: { $0.trimmingCharacters(in: .whitespaces) == trimmed }) {
                            let said = PRSaid(evidence: evidence(entry.path), match: .quote, text: trimmed)
                            if !(hunkSaid[entry.id] ?? []).contains(said) { hunkSaid[entry.id, default: []].append(said) }
                            mention(PRMention(match: .quote, text: trimmed, path: entry.path, hunk: entry.id))
                        }
                    }
                }
            }
        }
    }

    /// A blob link at a PR commit, or a files-tab link, that lands in a final hunk: (path, hunk, the link).
    func lineLinks(_ line: String, paths: [String], pr: [String]) -> [(String, Int, String)] {
        var out: [(String, Int, String)] = []
        let blob = #"https://github\.com/[A-Za-z0-9-]+/[A-Za-z0-9._-]+/blob/([0-9a-f]{7,40})/([^\s#)]+)#L([0-9]+)(-L([0-9]+))?"#
        for link in Self.matches(blob, in: line) {
            guard let match = try? NSRegularExpression(pattern: blob).firstMatch(in: link, range: NSRange(link.startIndex..., in: link)),
                  let shaRange = Range(match.range(at: 1), in: link), let pathRange = Range(match.range(at: 2), in: link),
                  let aRange = Range(match.range(at: 3), in: link), let a = Int(link[aRange]) else { continue }
            let b = Range(match.range(at: 5), in: link).flatMap { Int(link[$0]) } ?? a
            guard let sha = pr.first(where: { $0.hasPrefix(String(link[shaRange])) }) else { continue }
            let (_, at) = carry(path: String(link[pathRange]), line: a, end: b, from: sha)
            guard let at else { continue }
            for hunk in finalHunks(path: at.path, line: at.line, end: at.end, side: .new) { out.append((at.path, hunk, link)) }
        }
        let files = #"/pull/\#(gathered.number)/files#diff-([0-9a-f]{64})([RL])([0-9]+)"#
        for link in Self.matches(files, in: line) {
            guard let match = try? NSRegularExpression(pattern: files).firstMatch(in: link, range: NSRange(link.startIndex..., in: link)),
                  let hashRange = Range(match.range(at: 1), in: link), let sideRange = Range(match.range(at: 2), in: link),
                  let lineRange = Range(match.range(at: 3), in: link), let number = Int(link[lineRange]),
                  let path = paths.first(where: { Digest.sha256($0) == link[hashRange] }) else { continue }
            let side: Side = link[sideRange] == "R" ? .new : .old
            for hunk in finalHunks(path: path, line: number, end: number, side: side) { out.append((path, hunk, link)) }
        }
        return out
    }

    /// Tokens bounded by whitespace, a backtick, a quotation mark, a parenthesis, a comma or a colon.
    static func tokens(_ line: String) -> [String] {
        let bounds = CharacterSet.whitespaces.union(CharacterSet(charactersIn: "`\"'(),:"))
        return line.components(separatedBy: bounds).filter { !$0.isEmpty }
    }

    static func matches(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range, in: text).map { String(text[$0]) } }
    }

    /// Whether `word` occurs in `line` as a whole word.
    static func word(_ word: String, in line: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: word)
        return line.range(of: "(?<![A-Za-z0-9_])" + escaped + "(?![A-Za-z0-9_])", options: .regularExpression) != nil
    }
}
