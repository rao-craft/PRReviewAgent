//  WHAT: The trail's hunks, numbered once each across the whole trail, so a step, a decision, a file and `focus` name
//        the same hunk by the same id.

import Foundation

final class HunkBook {
    private(set) var hunks: [PRHunk] = []
    private var ids: [String: Int] = [:]

    /// The id of the hunk with these parts, numbered on first sight.
    func id(_ kind: HunkKind, step: Int?, path: String, text: String) -> Int {
        let key = "\(kind.rawValue)\u{0}\(step.map(String.init) ?? "")\u{0}\(path)\u{0}\(text)"
        if let id = ids[key] { return id }
        let id = hunks.count + 1
        ids[key] = id
        hunks.append(PRHunk(id: id, kind: kind, step: step, path: path, text: text))
        return id
    }

    func hunk(_ id: Int) -> PRHunk { hunks[id - 1] }

    /// The hunk, as a decision holds it.
    func hunk(_ id: Int, role: HunkRole) -> PRHunk {
        var hunk = hunks[id - 1]
        hunk.role = role
        return hunk
    }

    /// A git hunk's text as served: its `@@` line first.
    static func text(_ hunk: GitHunk) -> String {
        let head = "@@ -\(hunk.oldStart),\(hunk.oldCount) +\(hunk.newStart),\(hunk.newCount) @@"
        return hunk.text.hasPrefix("@@") ? hunk.text : head + "\n" + hunk.text
    }
}
