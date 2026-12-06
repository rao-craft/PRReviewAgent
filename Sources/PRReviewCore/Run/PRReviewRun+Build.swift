//  WHAT: A build, in order (§8.3): git on this Mac and new enough; which pull request (the link, the fields, or the
//        folder's branch through git's `status` and `list`); git's `history` once, its sign-in answer refused with the
//        reason word and the same call again, its manifest held to its rules; the records it wrote; which shas the
//        store serves; the base point and the iterations; the git layer (kept by key); the trail; then the trail and
//        the index kept and page 1 answered.

import Foundation

extension PRReviewRun {
    func build(_ request: PRReviewRequest, link: PullLink?, support: String) async throws -> PRReviewFacts {
        let store = TrailStore(support: support)
        try await checkGit()

        // Which pull request.
        var owner = link?.repository.owner, name = link?.repository.name
        var number = link?.number
        if link == nil {
            if let repository = request.repository {
                guard let named = RepoName.parse(repository) else { throw PRReviewError.call("`repository` reads \(repository): give it as `owner/name`.") }
                owner = named.owner
                name = named.name
            }
            number = request.number
            if number == nil {
                let (o, r, n) = try await folderPull(request.repository.flatMap(RepoName.parse))
                owner = o; name = r; number = n
            }
        }
        guard let number else { throw PRReviewError.call("Which pull request? Give `url` or `number`.") }

        // N2.
        try store.emptyScratch()
        let view: GitHistoryView
        do {
            view = try await reading.history(HistoryAsk(owner: owner, name: name, number: number, into: store.github))
        } catch let refusal as NeedRefusal {
            throw Self.refused(refusal)
        }
        guard let history = view.history, let access = history.access else {
            throw PRReviewFault("git's `history` answered no `history.access`: the answer does not read as `git-history/1`.")
        }
        let asked = owner.flatMap { o in name.map { RepoName(owner: o, name: $0) } }
        guard access.read else { throw signIn(view, access: access, asked: asked, number: number, request: request) }

        // The manifest.
        guard history.format == "git-history/1" else {
            throw PRReviewFault("git's `history` answered format \(history.format ?? "none"), and prreview reads `git-history/1`.")
        }
        guard history.number == number else {
            throw PRReviewFault("git's `history` answered for #\(history.number.map(String.init) ?? "none"), and the call named #\(number).")
        }
        guard let said = view.repository, let repository = RepoName.parse(said) else {
            throw PRReviewFault("git's `history` named no repository (`repository` reads \(view.repository ?? "nothing")).")
        }
        if let asked, !asked.same(as: repository) {
            throw PRReviewFault("git's `history` answered for \(repository), and the call named \(asked).")
        }
        let root = RecordFiles.standard(store.github) + "/"
        guard let storePath = history.store?.path, RecordFiles.standard(storePath).hasPrefix(root) else {
            throw PRReviewFault("git's `history` names its store at \(history.store?.path ?? "nowhere"), outside \(root): prreview reads only what git wrote into its support folder.")
        }
        let records = try RecordFiles(history.records ?? [], support: support)
        try records.check()
        guard let pull = try records.read(.pull, as: PullRecord.self), let head = pull.head?.sha else {
            throw PRReviewFault("git's `history` lists no readable `pull` record, and every build starts from it.")
        }

        let git = GitReader(runner: runner, store: storePath, limits: limits)
        var (gathered, plan) = try await gather(view: view, history: history, access: access, repository: said, number: number, pull: pull,
                                                head: head, records: records, git: git)
        if let kept = store.git(repository: said, number: number, key: plan.key) {
            gathered.layer = kept
        } else {
            gathered.layer = try await GitLayer(git: git, scratch: store.scratch).read(plan)
            try store.keep(gathered.layer, repository: said, number: number)
        }

        let reading = self.reading
        let texts = TextDiff(git: GitReader(runner: runner, store: nil, limits: limits), folder: store.scratch + "/text")
        let o = repository.owner, r = repository.name
        let trail = try await TrailBuild(gathered: gathered, texts: texts, runs: { id in
            do { return .read(try await reading.run(owner: o, name: r, id: id)) }
            catch let refusal as NeedRefusal { return .refused(refusal) }
            catch { return .refused(NeedRefusal(step: "runs", kind: "host", reasons: ["\(error)"])) }
        }).build()
        try store.keep(trail)
        note("Read \(trail.id): \(trail.steps.count) steps, \(trail.decisions.count) decisions, \(trail.files.count) files.")
        let focus = link.flatMap { FocusResolve.resolve($0, in: trail) }
        return try Self.page(Pages.trail(trail, focus: focus), request.page)
    }

    /// git is on the PATH, and at least 2.39.
    func checkGit() async throws {
        let git = GitReader(runner: runner, store: nil, limits: limits)
        let result = try await git.result(["version"], step: "version", inStore: false)
        guard let version = GitVersion(said: result.out) else {
            throw PRReviewFault("`git version` said \(result.text), which names no version.")
        }
        guard version >= GitVersion.floor else {
            throw PRReviewError(.device, "`git` is \(version), and prreview needs 2.39 or later (range-diff, remerge-diff, blame over a range). Install a newer git (`brew install git`) and call again.")
        }
    }

    /// N1 and N3: the folder's repository, its branch, and that branch's one open pull request.
    func folderPull(_ named: RepoName?) async throws -> (String, String, Int) {
        let status: GitStatusView
        do {
            status = try await reading.status()
        } catch let refusal as NeedRefusal {
            throw PRReviewError.call("Which repository? The call gives no `url` or `repository`, and the folder has no GitHub remote: GitAgent said \"\(refusal.reasons.joined(separator: " "))\". Give `url`, or `repository` as `owner/name`.")
        }
        if status.host == "gitlab" {
            throw PRReviewError.call("The folder's repository is on GitLab, and prreview reads GitHub pull requests only. Name a GitHub pull request with `url`.")
        }
        guard let repository = named ?? status.repository.flatMap(RepoName.parse) else {
            throw PRReviewError.call("Which repository? The call gives no `url` or `repository`, and the folder has no GitHub remote: GitAgent said \"\(status.repository ?? "no repository")\". Give `url`, or `repository` as `owner/name`.")
        }
        guard let branch = status.folder?.branch, !branch.isEmpty else {
            throw PRReviewError.call("Which pull request? `url` and `number` are left out, and the folder is on no branch. Give `url` or `number`.")
        }
        let pulls: [GitPullsView.Pull]
        do {
            pulls = try await reading.openPulls(owner: repository.owner, name: repository.name, branch: branch).pulls ?? []
        } catch let refusal as NeedRefusal {
            throw Self.refused(refusal)
        }
        guard pulls.count == 1 else {
            if pulls.isEmpty {
                throw PRReviewError.call("Which pull request? `url` and `number` are left out, and \(branch) has no open pull request in \(repository). Give `url` or `number`.")
            }
            let listed = pulls.map { "#\($0.number) \($0.title)" }.joined(separator: ", ")
            throw PRReviewError.call("Which pull request? `url` and `number` are left out, and \(branch) has \(pulls.count) open pull requests in \(repository): \(listed). Give `number`.")
        }
        return (repository.owner, repository.name, pulls[0].number)
    }

    /// A `git` refusal, kept as GitAgent said it: its kind (call, device, reach and host kept; anything else host).
    static func refused(_ refusal: NeedRefusal) -> PRReviewError {
        let kind = PRReviewError.Kind(rawValue: refusal.kind).flatMap { [.call, .device, .reach, .host].contains($0) ? $0 : nil } ?? .host
        return PRReviewError(kind, refusal.description)
    }

    /// `history` could not read the pull request: `reach`, with the reason word in backticks and the same call again.
    func signIn(_ view: GitHistoryView, access: GitHistoryView.Access, asked: RepoName?, number: Int, request: PRReviewRequest) -> PRReviewError {
        let pull = "\(view.repository ?? asked?.description ?? "the folder's repository")#\(number)"
        let again = request.given
        let reason = access.reason ?? "none"
        switch AccessReason(rawValue: reason) {
        case .signedOut:
            let page = view.signin?.url ?? "the page Craft shows"
            let code = view.signin?.code ?? "the code Craft shows"
            return PRReviewError(.reach, "`git` needs a sign-in to read \(pull) (`signed-out`): gh has no login, no GH_TOKEN is kept for git, and GitHub answers anonymously that it has no such pull request, so the repository is private or missing. git started gh's sign-in: the person opens \(page) and enters \(code) (Craft shows it on this call's card). Once they have, call prreview again with \(again).")
        case .privateOrMissing:
            let readers = (access.tried ?? []).filter { $0.status == 404 }.map { tried -> String in
                switch ReadAs(rawValue: tried.readAs ?? "") {
                case .gh: return "gh as \(tried.user ?? "its login")"
                case .token: return "the GH_TOKEN kept for git"
                case .anonymous, nil: return "anonymously"
                }
            }
            let said = readers.isEmpty ? "every reader git tried" : readers.joined(separator: ", ")
            return PRReviewError(.reach, "`git` cannot see \(pull) (`private-or-missing`): GitHub answered 404 to \(said), so the repository is private to accounts these are not, or there is no such pull request. git asks the person for GH_TOKEN, a token of an account that can see it, entered where Craft shows git's ask on this call's card, never in the conversation. Once it is kept, call prreview again with \(again).")
        case .tokenRefused:
            return PRReviewError(.reach, "`git` cannot read \(pull) (`token-refused`): GitHub refused the GH_TOKEN kept for git (401), and nothing else could see it. git asks the person for a new GH_TOKEN on this call's card, never in the conversation. Once it is kept, call prreview again with \(again).")
        case nil:
            let tried = (access.tried ?? []).map { "\($0.readAs ?? "?") \($0.status.map(String.init) ?? $0.skipped ?? "")" }.joined(separator: ", ")
            return PRReviewError(.reach, "`git` could not read \(pull) (`\(reason)`): git tried \(tried.isEmpty ? "no reader" : tried).")
        }
    }
}
