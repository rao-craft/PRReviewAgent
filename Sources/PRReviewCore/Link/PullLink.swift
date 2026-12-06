//  WHAT: A pull request named by its link: `https://github.com/<owner>/<name>/pull/<N>` with any tail of path segments,
//        a trailing slash, a query and a fragment, http or https in any case or none, `www.` or not; or the short form
//        `<owner>/<name>#<N>`. Parsed here, in the core, so a kept read and `focus` need no network; GitAgent's
//        `history` parses the same grammar, and one table (`Tests/Fixtures/links.json`) holds both to it.
//  PIN:  GITHUB ONLY, FOR NOW (2026-12-06). A link to another host, GitHub Enterprise included, is the caller's to
//        correct (`call`); so is a link to GitHub's API. A link that is not a pull request's, or a bare number, is
//        `input`.

import Foundation

public struct PullLink: Sendable, Equatable {
    /// The repository, in the case the link wrote it.
    public var repository: RepoName
    public var number: Int
    /// The path after `/pull/<N>`, without its slashes (`files`, `commits/<sha>`); nil when there is none.
    public var tail: String?
    /// What follows `?`, as given.
    public var query: String?
    /// What follows `#`, as given.
    public var fragment: String?
    /// Everything the link said after `/pull/<N>`, as given: what `focus.link` quotes.
    public var rest: String

    public init(repository: RepoName, number: Int, tail: String? = nil, query: String? = nil, fragment: String? = nil, rest: String = "") {
        self.repository = repository; self.number = number; self.tail = tail; self.query = query; self.fragment = fragment; self.rest = rest
    }

    /// Whether a `trail` answer to the link carries `focus`: it has a tail, a query or a fragment.
    public var focuses: Bool { tail != nil || query != nil || fragment != nil }

    /// `owner/name#N`.
    public var said: String { "\(repository)#\(number)" }

    /// The link read, or the refusal its form earns.
    public static func parse(_ given: String) throws -> PullLink {
        var text = given.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("<"), text.hasSuffix(">"), text.count >= 2 { text = String(text.dropFirst().dropLast()) }
        let notALink = PRReviewError.input(
            "`url` reads \(given): give a pull request's link (`https://github.com/owner/name/pull/7`) or `owner/name#7`.")

        var rest = text
        if let scheme = rest.range(of: "://") {
            let name = rest[..<scheme.lowerBound].lowercased()
            guard name == "http" || name == "https" else { throw notALink }
            rest = String(rest[scheme.upperBound...])
        } else if !looksLikeHost(rest) {
            return try short(text, given: given, notALink: notALink)
        }
        let slash = rest.firstIndex(of: "/") ?? rest.endIndex
        let host = rest[..<slash].lowercased()
        let path = String(rest[slash...])
        if host == "api.github.com" {
            let parts = path.split(separator: "/").map(String.init)
            let named = parts.count >= 5 && parts[0] == "repos" ? "`https://github.com/\(parts[1])/\(parts[2])/pull/\(parts[4])`"
                : "`https://github.com/<owner>/<name>/pull/<number>`"
            throw PRReviewError.call("`url` names GitHub's API (\(given)): give the pull request's page, \(named).")
        }
        guard host == "github.com" || host == "www.github.com" else {
            throw PRReviewError.call("`url` names \(host.isEmpty ? given : String(host)): prreview reads pull requests on github.com only, for now.")
        }
        // The path, then its query and fragment.
        var body = path
        var fragment: String?
        var query: String?
        if let hash = body.firstIndex(of: "#") {
            fragment = String(body[body.index(after: hash)...])
            body = String(body[..<hash])
        }
        if let mark = body.firstIndex(of: "?") {
            query = String(body[body.index(after: mark)...])
            body = String(body[..<mark])
        }
        let segments = body.split(separator: "/", omittingEmptySubsequences: false).map(String.init).dropFirst()
        let parts = Array(segments)
        guard parts.count >= 4, parts[2] == "pull" else { throw notALink }
        let name = RepoName.dropGit(parts[1])
        guard RepoName.isOwner(parts[0]), RepoName.isName(name), let number = number(parts[3]) else { throw notALink }
        let tailParts = parts.dropFirst(4).filter { !$0.isEmpty }
        // What followed `/pull/<N>` in the text as given, for `focus.link`.
        let marker = "/pull/" + parts[3]
        let said = text.range(of: marker).map { String(text[$0.upperBound...]) } ?? ""
        return PullLink(repository: RepoName(owner: parts[0], name: name), number: number,
                        tail: tailParts.isEmpty ? nil : tailParts.joined(separator: "/"),
                        query: query.flatMap { $0.isEmpty ? nil : $0 }, fragment: fragment.flatMap { $0.isEmpty ? nil : $0 }, rest: said)
    }

    /// `owner/name#N`.
    static func short(_ text: String, given: String, notALink: PRReviewError) throws -> PullLink {
        guard let hash = text.lastIndex(of: "#") else { throw notALink }
        guard let repository = RepoName.parse(String(text[..<hash])), let number = number(String(text[text.index(after: hash)...])) else {
            throw notALink
        }
        return PullLink(repository: repository, number: number)
    }

    /// A pull request's number: 1 to 10 digits, no leading zero.
    static func number(_ text: String) -> Int? {
        guard text.range(of: #"^[1-9][0-9]{0,9}$"#, options: .regularExpression) != nil else { return nil }
        return Int(text)
    }

    /// Whether a link with no scheme starts with a host (`github.com/…`, `gitlab.com/…`) rather than an owner.
    static func looksLikeHost(_ text: String) -> Bool {
        guard let first = text.split(separator: "/", maxSplits: 1).first, text.contains("/") else { return false }
        return first.contains(".") && !text.contains("#") || first.lowercased().hasSuffix("github.com")
    }
}
