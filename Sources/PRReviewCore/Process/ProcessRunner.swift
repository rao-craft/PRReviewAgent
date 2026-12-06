//  WHAT: Runs the real tools. Copied from GitAgent's `GitCore/Process/ProcessRunner.swift` (2c2dcc7), with its `quiet`
//        environment; it leaves out the detached start (prreview starts nothing that outlives a call) and lays a
//        command's own `environment` over the child's last.
//  PIN:  NOTHING ASKS. `GIT_TERMINAL_PROMPT=0` makes a git that would ask fail instead, and standard input is closed (or
//        holds the one patch given), so a call never waits on a person who is not there.

import Foundation

/// Runs the real tools: the one found on the PATH of the environment it was given, with that environment, told not to
/// ask, and ended when it does not answer in time.
public struct ProcessRunner: CommandRunning {
    public let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) { self.environment = environment }

    /// What every child is told beside its own environment: do not ask, do not page, do not colour.
    public static let quiet: [String: String] = [
        "GH_PROMPT_DISABLED": "1", "GH_NO_UPDATE_NOTIFIER": "1", "GH_PAGER": "cat",
        "NO_PROMPT": "1", "GIT_TERMINAL_PROMPT": "0", "GIT_PAGER": "cat", "PAGER": "cat", "NO_COLOR": "1",
    ]

    /// The environment a child of `command` is given: the one this runner was given, told not to ask, then the
    /// command's own.
    func child(_ command: Command) -> [String: String] {
        var child = environment
        for (key, value) in Self.quiet { child[key] = value }
        for (key, value) in command.environment { child[key] = value }
        return child
    }

    public func run(_ command: Command) async -> CommandResult {
        guard let path = ToolFinder.find(command.tool, path: environment["PATH"]) else {
            return CommandResult(status: 127, ending: .missing)
        }
        let running = RunningProcess()
        let environment = child(command)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async {
                    continuation.resume(returning: running.run(path: path, command: command, environment: environment))
                }
            }
        } onCancel: {
            running.stop()
        }
    }
}
