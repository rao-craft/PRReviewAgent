//  WHAT: Every answer cut to at most 8,000 characters of canonical JSON (the answer as a host shows it, `paths` and
//        `more` included). A `trail` page carries the trail, the pull request, the iterations and `focus`, then fills
//        decisions, gaps, steps and files item by item. A unit page carries the unit's header and gaps, then fills its
//        lists in order. A hunk, quote or `said` longer than an empty page's room is split by lines into parts; nothing
//        is dropped.

import Foundation

public enum Pages {
    public static let budget = 8_000
    /// `"paths":[],` and room for `"more":{"of":…,"page":…},`.
    static let reserve = 11 + 40

    static func size(_ facts: PRReviewFacts) -> Int { CanonicalJSON.size(facts) + reserve }

    static func fits(_ facts: PRReviewFacts) -> Bool { size(facts) <= budget }

    /// Pages of a `trail` answer.
    public static func trail(_ kept: KeptTrail, focus: PRFocus?) -> [PRReviewFacts] {
        let index = kept.index
        let empty = PRReviewFacts(action: PRReviewAction.trail.rawValue, trail: index.trail, pull: index.pull, iterations: index.iterations,
                                  decisions: [], gaps: [], steps: [], files: [], focus: focus)
        var pages: [PRReviewFacts] = []
        var page = empty
        var filled = false
        func add(_ apply: (inout PRReviewFacts) -> Void) {
            var next = page
            apply(&next)
            if fits(next) || !filled {
                page = next
            } else {
                pages.append(page)
                page = empty
                apply(&page)
            }
            filled = true
        }
        for row in index.decisions { add { $0.decisions!.append(row) } }
        for row in index.gaps { add { $0.gaps!.append(row) } }
        for row in index.steps { add { $0.steps!.append(row) } }
        for row in index.files { add { $0.files!.append(row) } }
        pages.append(page)
        return numbered(pages)
    }

    /// Pages of a `step` answer.
    public static func step(_ unit: KeptUnit<PRStep>, trail: PRTrail) -> [PRReviewFacts] {
        var header = unit.value
        header.edits = header.edits.map { _ in [] }
        header.checks = header.checks.map { _ in [] }
        header.comments = header.comments.map { _ in [] }
        header.hunks = []
        let said = header.said
        header.said = nil
        let make = { (value: PRStep) in PRReviewFacts(action: PRReviewAction.step.rawValue, trail: trail, gaps: unit.gaps, step: value) }
        var items: [(inout PRStep) -> Void] = []
        for edit in unit.value.edits ?? [] { items.append { $0.edits!.append(edit) } }
        for check in unit.value.checks ?? [] { items.append { $0.checks!.append(check) } }
        for comment in unit.value.comments ?? [] { items.append { $0.comments!.append(comment) } }
        for hunk in unit.value.hunks {
            for part in parts(hunk, room: room(make(header))) { items.append { $0.hunks.append(part) } }
        }
        // `said` first, split when it does not fit an empty page.
        var heads: [PRStep] = []
        if let said {
            var whole = header
            whole.said = said
            if fits(make(whole)) {
                heads = [whole]
            } else {
                let chunks = split(said, room: room(make(header)) - 40)
                heads = chunks.enumerated().map { index, chunk in
                    var part = header
                    part.said = chunk
                    part.saidPart = PRPart(part: index + 1, of: chunks.count)
                    return part
                }
            }
        } else {
            heads = [header]
        }
        var pages = heads.dropLast().map(make)
        pages += fill(heads.last!, items: items, make: make, reset: { _ in header })
        return numbered(pages)
    }

    /// Pages of a `decision` answer.
    public static func decision(_ unit: KeptUnit<PRDecision>, trail: PRTrail) -> [PRReviewFacts] {
        var header = unit.value
        header.evidence = []
        header.hunks = []
        let make = { (value: PRDecision) in PRReviewFacts(action: PRReviewAction.decision.rawValue, trail: trail, gaps: unit.gaps, decision: value) }
        let space = room(make(header))
        var items: [(inout PRDecision) -> Void] = []
        for item in unit.value.evidence { for part in parts(item, room: space) { items.append { $0.evidence.append(part) } } }
        for hunk in unit.value.hunks { for part in parts(hunk, room: space) { items.append { $0.hunks.append(part) } } }
        return numbered(fill(header, items: items, make: make, reset: { _ in header }))
    }

    /// Pages of a `file` answer.
    public static func file(_ unit: KeptUnit<PRFile>, trail: PRTrail) -> [PRReviewFacts] {
        var header = unit.value
        header.hunks = []
        header.evidence = []
        let make = { (value: PRFile) in PRReviewFacts(action: PRReviewAction.file.rawValue, trail: trail, gaps: unit.gaps, file: value) }
        let space = room(make(header))
        var items: [(inout PRFile) -> Void] = []
        for entry in unit.value.hunks {
            var bare = entry
            bare.hunk.text = ""
            let left = space - CanonicalJSON.size(bare)
            for part in parts(entry.hunk, room: left) {
                var piece = entry
                piece.hunk = part
                items.append { $0.hunks.append(piece) }
            }
        }
        for item in unit.value.evidence { for part in parts(item, room: space) { items.append { $0.evidence.append(part) } } }
        return numbered(fill(header, items: items, make: make, reset: { _ in header }))
    }

    /// Pages of an `iteration` answer.
    public static func iteration(_ unit: KeptUnit<PRIteration>, trail: PRTrail) -> [PRReviewFacts] {
        var header = unit.value
        header.steps = []
        header.commits = []
        header.rewrite?.pairs = []
        header.rewrite?.interdiffs = []
        let make = { (value: PRIteration) in PRReviewFacts(action: PRReviewAction.iteration.rawValue, trail: trail, gaps: unit.gaps, iteration: value) }
        let space = room(make(header))
        var items: [(inout PRIteration) -> Void] = []
        for row in unit.value.steps { items.append { $0.steps.append(row) } }
        for row in unit.value.commits { items.append { $0.commits.append(row) } }
        for pair in unit.value.rewrite?.pairs ?? [] { items.append { $0.rewrite?.pairs.append(pair) } }
        for hunk in unit.value.rewrite?.interdiffs ?? [] { for part in parts(hunk, room: space) { items.append { $0.rewrite?.interdiffs.append(part) } } }
        return numbered(fill(header, items: items, make: make, reset: { _ in header }))
    }

    /// Items added to `start` until one does not fit, which starts the next page from `reset`.
    static func fill<Unit>(_ start: Unit, items: [(inout Unit) -> Void], make: (Unit) -> PRReviewFacts, reset: (Unit) -> Unit) -> [PRReviewFacts] {
        var pages: [PRReviewFacts] = []
        var current = start
        var filled = false
        for apply in items {
            var next = current
            apply(&next)
            if fits(make(next)) || !filled {
                current = next
            } else {
                pages.append(make(current))
                current = reset(current)
                apply(&current)
            }
            filled = true
        }
        pages.append(make(current))
        return pages
    }

    /// The characters left on a page that holds `facts`.
    static func room(_ facts: PRReviewFacts) -> Int { budget - size(facts) }

    /// `hunk` as one part, or split by lines into parts that each fit `room`.
    static func parts(_ hunk: PRHunk, room: Int) -> [PRHunk] {
        var bare = hunk
        bare.text = ""
        let left = room - CanonicalJSON.size(bare) - 30
        guard CanonicalJSON.size(hunk) > room, left > 0 else { return [hunk] }
        let chunks = split(hunk.text, room: left)
        return chunks.enumerated().map { index, chunk in
            var part = hunk
            part.text = chunk
            part.part = index + 1
            part.of = chunks.count
            return part
        }
    }

    static func parts(_ item: PREvidence, room: Int) -> [PREvidence] {
        var bare = item
        bare.quote = ""
        let left = room - CanonicalJSON.size(bare) - 30
        guard CanonicalJSON.size(item) > room, left > 0 else { return [item] }
        let chunks = split(item.quote, room: left)
        return chunks.enumerated().map { index, chunk in
            var part = item
            part.quote = chunk
            part.part = index + 1
            part.of = chunks.count
            return part
        }
    }

    /// `text` cut at line ends into chunks whose JSON form fits `room`; a single longer line is cut by characters.
    static func split(_ text: String, room: Int) -> [String] {
        let room = max(room, 200)
        var chunks: [String] = []
        var current = ""
        func measure(_ value: String) -> Int { CanonicalJSON.size(value) }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            let candidate = current.isEmpty ? line : current + "\n" + line
            if measure(candidate) <= room {
                current = candidate
                continue
            }
            if !current.isEmpty { chunks.append(current) }
            current = ""
            var rest = Substring(line)
            while measure(String(rest)) > room {
                var count = min(rest.count, room / 2)
                while count > 1 && measure(String(rest.prefix(count))) > room { count = count * 3 / 4 }
                chunks.append(String(rest.prefix(count)))
                rest = rest.dropFirst(count)
            }
            current = String(rest)
        }
        chunks.append(current)
        return chunks
    }

    /// `more` set on every page when there is more than one.
    static func numbered(_ pages: [PRReviewFacts]) -> [PRReviewFacts] {
        guard pages.count > 1 else { return pages }
        return pages.enumerated().map { index, page in
            var page = page
            page.more = PRMore(page: index + 1, of: pages.count)
            return page
        }
    }
}
