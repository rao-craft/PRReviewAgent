//  WHAT: A unified diff as git prints it (`diff-tree -p`, `diff`, `show --remerge-diff`, `-U0`) read into files and
//        hunks: renames, new and deleted files, binaries, and remerge-diff's own lines.

import Foundation

public enum DiffParse {
    public static func parse(_ output: String) -> [GitFile] {
        var files: [GitFile] = []
        var current: GitFile?
        var hunk: (head: GitHunk, lines: [String])?

        func closeHunk() {
            guard let open = hunk, current != nil else { hunk = nil; return }
            var made = open.head
            made.text = open.lines.joined(separator: "\n")
            current?.hunks.append(made)
            hunk = nil
        }
        func closeFile() {
            closeHunk()
            if let file = current { files.append(file) }
            current = nil
        }

        for raw in output.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw)
            if line.hasPrefix("diff --git ") {
                closeFile()
                current = GitFile(path: headerPath(line) ?? "", status: .modified)
                continue
            }
            guard current != nil else { continue }
            if let open = hunk {
                if line.hasPrefix(" ") || line.hasPrefix("+") || line.hasPrefix("-") || line.hasPrefix("\\") {
                    // A hunk ends when its counts are used up; `---`/`+++` after that start a file's header.
                    let used = open.lines.dropFirst().reduce(into: (old: 0, new: 0)) { counts, text in
                        if text.hasPrefix(" ") { counts.old += 1; counts.new += 1 } else if text.hasPrefix("-") { counts.old += 1 } else if text.hasPrefix("+") { counts.new += 1 }
                    }
                    if used.old < open.head.oldCount || used.new < open.head.newCount || line.hasPrefix("\\") {
                        hunk?.lines.append(line)
                        continue
                    }
                }
                closeHunk()
            }
            if line.hasPrefix("@@ "), let head = hunkHead(line) {
                hunk = (head, [line])
            } else if line.hasPrefix("new file mode") {
                current?.status = .added
            } else if line.hasPrefix("deleted file mode") {
                current?.status = .deleted
            } else if line.hasPrefix("rename from ") {
                current?.was = String(line.dropFirst("rename from ".count))
                current?.status = .renamed
            } else if line.hasPrefix("rename to ") {
                current?.path = String(line.dropFirst("rename to ".count))
                current?.status = .renamed
            } else if line.hasPrefix("Binary files ") {
                current?.binary = true
            } else if line.hasPrefix("remerge ") {
                current?.remerge = line
            } else if line.hasPrefix("--- ") {
                let path = line.dropFirst(4)
                if path.hasPrefix("a/"), current?.status != .renamed { current?.was = nil }
            } else if line.hasPrefix("+++ ") {
                let path = line.dropFirst(4)
                if path.hasPrefix("b/"), current?.status != .renamed { current?.path = String(path.dropFirst(2)) }
            }
        }
        closeFile()
        return files
    }

    /// The path of `diff --git a/<p> b/<p>`, when both sides name one path.
    static func headerPath(_ line: String) -> String? {
        let rest = line.dropFirst("diff --git ".count)
        guard rest.hasPrefix("a/") else { return nil }
        let count = rest.count
        guard count >= 5, (count - 3) % 2 == 0 else { return nil }
        let half = (count - 3) / 2
        let first = rest.dropFirst(2).prefix(half)
        let second = rest.suffix(half)
        return first == second ? String(first) : String(rest.split(separator: " b/").last ?? "")
    }

    /// `@@ -a,b +c,d @@ …` read.
    public static func hunkHead(_ line: String) -> GitHunk? {
        guard let regex = try? NSRegularExpression(pattern: #"^@@+ -([0-9]+)(?:,([0-9]+))? \+([0-9]+)(?:,([0-9]+))? @@"#),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else { return nil }
        func number(_ index: Int, _ fallback: Int) -> Int {
            guard let range = Range(match.range(at: index), in: line) else { return fallback }
            return Int(line[range]) ?? fallback
        }
        return GitHunk(oldStart: number(1, 0), oldCount: number(2, 1), newStart: number(3, 0), newCount: number(4, 1), text: line)
    }
}
