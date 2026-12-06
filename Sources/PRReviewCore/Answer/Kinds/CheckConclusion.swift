//  WHAT: How one check run or status ended, in GitHub's words with dashes.

import Foundation

public enum CheckConclusion: String, Codable, Sendable, CaseIterable {
    case success, failure, cancelled, timedOut = "timed-out", skipped, neutral, actionRequired = "action-required"
    case startupFailure = "startup-failure", stale, pending, error

    /// A check run's `conclusion` (or its `status` while it runs), or a status's `state`.
    public init(github: String?, running: Bool = false) {
        guard let github, !running else { self = .pending; return }
        self = CheckConclusion(rawValue: github.lowercased().replacingOccurrences(of: "_", with: "-")) ?? .neutral
    }

    /// Red: failure, timed-out, cancelled, action-required, startup-failure or error.
    public var red: Bool { [.failure, .timedOut, .cancelled, .actionRequired, .startupFailure, .error].contains(self) }
    /// Green: success.
    public var green: Bool { self == .success }
}
