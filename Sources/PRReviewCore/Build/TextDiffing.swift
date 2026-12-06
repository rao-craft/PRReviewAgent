//  WHAT: What a build asks for the diff between two revisions of a text: `TextDiff` over scratch files in the run, a
//        recorded answer in a test that needs no git.

import Foundation

public protocol TextDiffing: Sendable {
    func diff(_ before: String, _ after: String) async throws -> String
}

extension TextDiff: TextDiffing {}
