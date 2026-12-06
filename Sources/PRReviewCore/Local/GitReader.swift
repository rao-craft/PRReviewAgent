//  WHAT: Every git command prreview runs, through one door: on the store GitAgent fetched (`-C X`) or on scratch files,
//        under an isolated config, with every transport refused, ended past its limit and refused as `reach` naming the
//        command and the step.
//  PIN:  NO TRANSPORT (2026-12-06). `-c protocol.allow=never` makes git refuse every transport, `file` included, and
//        `GIT_NO_LAZY_FETCH=1` keeps a missing object from being fetched: no command reaches the network. The store has
//        every object (GitAgent fetched it whole), so no read needs one.
//  PIN:  THE SAME BYTES ON EVERY MAC. No global or system config, no attributes file, C locale, UTC, myers with renames
//        and the indent heuristic, and `--no-ext-diff --no-textconv` on every diff the run asks for.

import Foundation

public struct GitReader: Sendable {
    public let runner: any CommandRunning
    /// The bare repository read; nil for a command on files (`diff --no-index`).
    public let store: String?
    public let limits: PRReviewLimits

    public init(runner: any CommandRunning, store: String?, limits: PRReviewLimits) {
        self.runner = runner; self.store = store; self.limits = limits
    }

    /// What every git child is told, over the runner's quiet set.
    public static let environment: [String: String] = [
        "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1", "LC_ALL": "C", "TZ": "UTC", "GIT_PAGER": "cat",
        "GIT_TERMINAL_PROMPT": "0", "GIT_NO_LAZY_FETCH": "1",
    ]

    /// What every git command carries before its subcommand.
    public static let config: [String] = [
        "-c", "protocol.allow=never", "-c", "core.quotepath=off", "-c", "color.ui=never", "-c", "diff.algorithm=myers",
        "-c", "diff.renames=true", "-c", "diff.indentHeuristic=true", "-c", "core.attributesFile=/dev/null",
    ]

    /// The command `arguments` runs, `-C` and `-c` included.
    public func command(_ arguments: [String], input: String? = nil, environment: [String: String] = [:], inStore: Bool = true) -> Command {
        let place = inStore ? store.map { ["-C", $0] } ?? [] : []
        var env = Self.environment
        for (key, value) in environment { env[key] = value }
        return Command("git", place + Self.config + arguments, seconds: limits.git, input: input.map(CommandInput.init), environment: env)
    }

    /// The command as typed, without `-C` and `-c`: what a git-derived quote names as its `read`.
    public static func typed(_ arguments: [String]) -> String { (["git"] + arguments).joined(separator: " ") }

    /// How `arguments` ended, whatever its status; `step` names it in a refusal.
    public func result(_ arguments: [String], step: String, input: String? = nil, environment: [String: String] = [:],
                       inStore: Bool = true) async throws -> CommandResult {
        let result = await runner.run(command(arguments, input: input, environment: environment, inStore: inStore))
        switch result.ending {
        case .missing:
            throw PRReviewError(.device, "`git` is not on the PATH. Install the command line tools (`xcode-select --install`) and call again.")
        case .timedOut:
            let words = arguments.prefix(3).joined(separator: " ")
            let seconds = limits.git == limits.git.rounded() ? String(Int(limits.git)) : String(limits.git)
            throw PRReviewError(.reach, "`git \(words)` (\(step)) did not answer in \(seconds) seconds and was ended. Call again; if it recurs, the store at \(store ?? "the scratch folder") may be damaged: call `trail` again.")
        case .exited:
            return result
        }
    }

    /// What `arguments` printed; a status other than 0 is a fault, quoting git.
    public func read(_ arguments: [String], step: String, input: String? = nil, environment: [String: String] = [:],
                     inStore: Bool = true) async throws -> String {
        let result = try await result(arguments, step: step, input: input, environment: environment, inStore: inStore)
        guard result.status == 0 else {
            throw PRReviewFault("\(Self.typed(arguments)) (\(step)) exited \(result.status): \(result.tail())")
        }
        return result.out
    }

    /// Whether the store has `sha` as a commit.
    public func has(_ sha: String) async throws -> Bool {
        guard sha.range(of: #"^[0-9a-f]{40}$"#, options: .regularExpression) != nil else { return false }
        return try await result(["cat-file", "-e", sha + "^{commit}"], step: "served").status == 0
    }
}
