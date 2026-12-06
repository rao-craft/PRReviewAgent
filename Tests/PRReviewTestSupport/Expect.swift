//  WHAT: Small readers the suites share: a trail's decisions as (kind, basis, outcome) rows, a unit by id, the fixture's
//        sha by name.

import Foundation
import PRReviewCore

public extension KeptTrail {
    /// Each decision as `kind basis: fact fact …`.
    var decisionRows: [String] {
        decisions.map { unit in
            let d = unit.value
            return "\(d.kind.rawValue) \(d.basis.rawValue): " + d.outcome.map(\.fact.rawValue).joined(separator: " ")
        }
    }

    /// Each step as `id kind`.
    var stepRows: [String] { steps.map { "\($0.value.id) \($0.value.kind.rawValue)" } }

    func step(_ id: Int) -> PRStep { steps[id - 1].value }
    func decision(_ id: Int) -> PRDecision { decisions[id - 1].value }
    func file(_ path: String) -> PRFile? { files.first { $0.value.path == path }?.value }

    /// The commit step of the fixture commit `name`.
    func step(of name: String, fixture: FixtureRepo = .shared) -> PRStep? {
        steps.map(\.value).first { $0.commit == fixture.sha(name) && ($0.kind == .commit || $0.kind == .mergeIn) }
    }
}
