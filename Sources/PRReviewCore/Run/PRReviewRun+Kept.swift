//  WHAT: Kept reads: which trail (by id, by link or number, or the only one), which unit, which page, with `focus`
//        resolved against the trail's anchors and a file's base history read (or made once with G12) beside it. No
//        `git` agent is called and nothing reaches the network.

import Foundation

extension PRReviewRun {
    func kept(_ request: PRReviewRequest, action: PRReviewAction, link: PullLink?, store: TrailStore) async throws -> PRReviewFacts {
        let (row, trail) = try which(request, link: link, store: store)
        let header = trail.index.trail
        switch action {
        case .trail:
            let focus = link.flatMap { FocusResolve.resolve($0, in: trail) }
            return try Self.page(Pages.trail(trail, focus: focus), request.page)
        case .step:
            let id = request.step ?? 0
            guard id >= 1, id <= trail.steps.count else {
                throw PRReviewError.call("The trail has steps 1–\(trail.steps.count), and the call asked for \(id).")
            }
            return try Self.page(Pages.step(trail.steps[id - 1], trail: header), request.page)
        case .decision:
            let id = request.decision ?? 0
            guard id >= 1, id <= trail.decisions.count else {
                throw PRReviewError.call(trail.decisions.isEmpty ? "The trail has no decisions, and the call asked for \(id)."
                                         : "The trail has decisions 1–\(trail.decisions.count), and the call asked for \(id).")
            }
            return try Self.page(Pages.decision(trail.decisions[id - 1], trail: header), request.page)
        case .iteration:
            let id = request.iteration ?? 0
            guard id >= 1, id <= trail.iterations.count else {
                throw PRReviewError.call("The trail has iterations 1–\(trail.iterations.count), and the call asked for \(id).")
            }
            return try Self.page(Pages.iteration(trail.iterations[id - 1], trail: header), request.page)
        case .file:
            let path = request.path ?? ""
            guard var unit = trail.files.first(where: { $0.value.path == path }) else {
                let names = trail.index.files
                var listed = names.prefix(10).joined(separator: ", ")
                if names.count > 10 { listed += ", and \(names.count - 10) more" }
                if names.isEmpty { listed = "none" }
                throw PRReviewError.call("The trail's files are \(listed); `path` reads \(path).")
            }
            if let depth = request.depth {
                guard depth >= 1 else { throw PRReviewError.call("`depth` reads \(depth): give 1 or more.") }
                unit.value = try await history(of: unit.value, depth: depth, trail: trail, file: row.file, store: store)
            }
            return try Self.page(Pages.file(unit, trail: header), request.page)
        }
    }

    /// The kept trail a follow-up reads (§8.2).
    func which(_ request: PRReviewRequest, link: PullLink?, store: TrailStore) throws -> (TrailIndex.Row, KeptTrail) {
        let rows = try store.index().trails
        if let id = request.trail {
            guard let row = rows.first(where: { $0.id == id }) else {
                throw PRReviewError.call("No trail `\(id)` is kept: call `trail` with `url` or `number` to read the pull request.")
            }
            if let link, !(RepoName.parse(row.repository).map { $0.same(as: link.repository) } ?? false) || row.number != link.number {
                throw PRReviewError.call("`url` names \(link.said), and `trail` names \(row.repository)#\(row.number): give one.")
            }
            return (row, try store.trail(file: row.file))
        }
        if let number = link?.number ?? request.number {
            var named = rows.filter { $0.number == number }
            let repository = link?.repository ?? request.repository.flatMap(RepoName.parse)
            if request.repository != nil, repository == nil {
                throw PRReviewError.call("`repository` reads \(request.repository ?? ""): give it as `owner/name`.")
            }
            if let repository { named = named.filter { RepoName.parse($0.repository)?.same(as: repository) ?? false } }
            let repositories = Array(Set(named.map { $0.repository.lowercased() }))
            if repositories.count > 1 {
                let said = named.map(\.repository).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.joined(separator: ", ")
                throw PRReviewError.call("#\(number) is kept for \(said): give `repository`, or `url`.")
            }
            guard let row = named.max(by: { ($0.updated, $0.id) < ($1.updated, $1.id) }) else {
                let place = repository.map { " in \($0)" } ?? ""
                throw PRReviewError.call("No trail of #\(number)\(place) is kept: call `trail` with `url` (or `number` \(number)) first.")
            }
            return (row, try store.trail(file: row.file))
        }
        guard rows.count == 1, let row = rows.first else {
            if rows.isEmpty { throw PRReviewError.call("No trail is kept: call `trail` with `url` or `number` to read the pull request.") }
            throw PRReviewError.call("\(rows.count) trails are kept: give `trail`, an id an answer gave, or `url`.")
        }
        return (row, try store.trail(file: row.file))
    }
}
