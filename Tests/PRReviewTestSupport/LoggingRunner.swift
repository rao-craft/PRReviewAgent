//  WHAT: The real runner, logging every command line it runs and its output, so a test reads which git commands prreview
//        ran, and that none reached past the store.

import Foundation
import PRReviewCore

public struct LoggingRunner: CommandRunning {
    public final class Log: @unchecked Sendable {
        private let lock = NSLock()
        private var _commands: [Command] = []
        private var _outputs: [String] = []
        public init() {}
        public var commands: [Command] { lock.withLock { _commands } }
        public var outputs: [String] { lock.withLock { _outputs } }
        public var lines: [String] { commands.map(\.line) }
        func add(_ command: Command, _ result: CommandResult) { lock.withLock { _commands.append(command); _outputs.append(result.out) } }
        public func clear() { lock.withLock { _commands = []; _outputs = [] } }
    }

    public let inner: ProcessRunner
    public let log: Log

    public init(environment: [String: String], log: Log = Log()) {
        inner = ProcessRunner(environment: environment)
        self.log = log
    }

    public func run(_ command: Command) async -> CommandResult {
        let result = await inner.run(command)
        log.add(command, result)
        return result
    }
}
