//  WHAT: One run of a tool: which, with what words, where, for how long at most, what it reads on its standard input,
//        and what its environment adds. Copied from GitAgent's `GitCore/Process/Command.swift` (2c2dcc7), with the
//        environment a git read needs (`GIT_INDEX_FILE` for the fold check) in place of GitAgent's withheld one:
//        prreview hands no child a secret.

import Foundation

/// One run of a tool: which, with what words, where, for how long at most, and what it reads on its standard input.
public struct Command: Sendable, Equatable {
    /// The tool's name (`git`): looked for on the PATH, never a path of its own.
    public var tool: String
    public var arguments: [String]
    /// The folder it runs in; nil runs where the process is.
    public var directory: String?
    /// How long it may take before it is ended.
    public var seconds: Double
    /// What it reads on its standard input; nil closes it. Never part of `line`.
    public var input: CommandInput?
    /// Variables laid over the child's environment last, for this command alone. Never part of `line`.
    public var environment: [String: String]

    public init(_ tool: String, _ arguments: [String], in directory: String? = nil, seconds: Double = 60, input: CommandInput? = nil,
                environment: [String: String] = [:]) {
        self.tool = tool; self.arguments = arguments; self.directory = directory; self.seconds = seconds; self.input = input
        self.environment = environment
    }

    /// The command as a person would type it, for a note and for a recording's key. Its standard input is not in it.
    public var line: String { ([tool] + arguments).joined(separator: " ") }
}
