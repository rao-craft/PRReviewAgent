//  WHAT: `focus`: what a link's tail or fragment names, resolved against a kept trail's anchors and final files, so a
//        kept read resolves it with no network. Nothing found is `found: false`, never a refusal.

import Foundation

public enum FocusResolve {
    public static func resolve(_ link: PullLink, in kept: KeptTrail) -> PRFocus? {
        guard link.focuses else { return nil }
        let said = link.rest
        if let fragment = link.fragment {
            switch LinkFragment(fragment) {
            case .reviewComment(let id):
                guard let anchor = kept.anchors.comments[String(id)] else { return PRFocus(link: said, names: .reviewComment, found: false) }
                let about = anchor.decision.flatMap { d in kept.decisions.first { $0.value.id == d }?.value.about }
                return PRFocus(link: said, names: .reviewComment, found: true, step: anchor.step, decision: anchor.decision, path: about?.path,
                               hunk: anchor.hunk, line: about?.line, end: about?.end, side: about?.side)
            case .issueComment(let id):
                guard let anchor = kept.anchors.issueComments[String(id)] else { return PRFocus(link: said, names: .issueComment, found: false) }
                return PRFocus(link: said, names: .issueComment, found: true, step: anchor.step)
            case .review(let id):
                guard let anchor = kept.anchors.reviews[String(id)] else { return PRFocus(link: said, names: .review, found: false) }
                return PRFocus(link: said, names: .review, found: true, step: anchor.step, decision: anchor.decision)
            case .fileLine(let hash, let side, let line, let end):
                let match = kept.files.first { unit in
                    hash.count == 64 ? Digest.sha256(unit.value.path) == hash : Digest.md5(unit.value.path) == hash
                }
                guard let file = match?.value else { return PRFocus(link: said, names: .fileLine, found: false) }
                guard let line else { return PRFocus(link: said, names: .fileLine, found: true, path: file.path) }
                let side = side ?? .new
                let hunk = file.hunks.first { entry in
                    guard let head = DiffParse.hunkHead(entry.hunk.text.split(separator: "\n").first.map(String.init) ?? "") else { return false }
                    return head.holds(line, on: side)
                }
                return PRFocus(link: said, names: .fileLine, found: hunk != nil, path: file.path, hunk: hunk?.hunk.id, line: line,
                               end: end, side: side)
            case .other:
                return PRFocus(link: said, names: .other, found: false)
            }
        }
        if let tail = link.tail {
            let parsed = LinkTail(tail)
            switch parsed {
            case .files, .commits, .checks: return PRFocus(link: said, names: parsed.target, found: true)
            case .commit(let prefix):
                let shas = kept.anchors.commits.keys.filter { $0.hasPrefix(prefix) }
                guard shas.count == 1, let anchor = kept.anchors.commits[shas[0]] else { return PRFocus(link: said, names: .commit, found: false) }
                return PRFocus(link: said, names: .commit, found: true, step: anchor.step, iteration: anchor.iteration)
            case .other:
                return PRFocus(link: said, names: .other, found: false)
            }
        }
        return PRFocus(link: said, names: .pull, found: true)
    }
}
