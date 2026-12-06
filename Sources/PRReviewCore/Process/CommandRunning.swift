//  WHAT: The one door every process goes through. Copied from GitAgent's `GitCore/Process/CommandRunning.swift`
//        (2c2dcc7), keeping only `run(_:)`: prreview starts nothing that outlives its call.

import Foundation

/// The one door every process goes through. The real one runs the tool it finds on the PATH; a test wraps it to log
/// every command, so a test reads which git commands ran and that no other tool did.
public protocol CommandRunning: Sendable {
    /// Runs a command to its end, or to its time limit.
    func run(_ command: Command) async -> CommandResult
}
