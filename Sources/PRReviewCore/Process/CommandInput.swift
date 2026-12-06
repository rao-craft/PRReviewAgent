//  WHAT: What one command reads on its standard input. Copied from GitAgent's `GitCore/Process/CommandInput.swift`
//        (2c2dcc7); here it carries a patch (`git patch-id`, `git apply --check`), never a token.

import Foundation

/// What one command is given on its standard input: a patch a git read takes.
public struct CommandInput: Sendable, Equatable, CustomStringConvertible {
    public let data: Data

    /// `text` as it is: a patch ends with its own newline.
    public init(_ text: String) { data = Data(text.utf8) }

    public var description: String { "standard input, \(data.count) bytes" }
}
