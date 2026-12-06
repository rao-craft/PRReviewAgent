// swift-tools-version:6.0
// PRReviewAgent: a GitHub pull request's whole history, as a Granite agent package. One tool, `prreview`, that reads
// every pushed iteration (with git's range-diff between them), commit, review, thread, comment, edit, check and event
// of a pull request named by number or by link, open, draft, closed or merged, into one ordered trail of steps, finds
// the decisions in it by fixed rules, and cuts the final diff by file, each quoted from its source with the hunks it
// touched. It only looks. Every GitHub read is GitAgent's, through the host: `git`'s `history` fetches the pull
// request's objects and writes GitHub's records into prreview's support folder, signed in or anonymously, and
// prreview's own git is local and read-only. The machinery is a library of its own, PRReviewCore (no Granite).

import PackageDescription

let package = Package(
    name: "PRReviewAgent",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "PRReviewAgent", targets: ["PRReviewAgent"]),
        .library(name: "PRReviewCore", targets: ["PRReviewCore"]),
    ],
    dependencies: [
        // PIN: GRANITE AT A REVISION (2026-12-06). An installer resolves the runner afresh, so a branch would build
        //      whatever Granite's main is that day; this is the Granite (declared actions, `needs`) it is tested against,
        //      the one its sibling agents pin.
        .package(url: "https://github.com/riteshpakala/Granite.git", revision: "37777b76273e3d859389f639f18f9d8716f211ae"),
    ],
    targets: [
        // The machinery, extractable on its own: the link, the records, the trail, the pages. No Granite, no UI.
        .target(name: "PRReviewCore", swiftSettings: [.swiftLanguageMode(.v6)]),
        .target(name: "PRReviewAgent",
                dependencies: ["PRReviewCore", .product(name: "GraniteAgents", package: "Granite")],
                swiftSettings: [.swiftLanguageMode(.v6)]),
        // The fixture repository, the fake `history` and the tripwire, shared by both suites; no product.
        .target(name: "PRReviewTestSupport", dependencies: ["PRReviewCore"], path: "Tests/PRReviewTestSupport",
                swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "PRReviewCoreTests", dependencies: ["PRReviewCore", "PRReviewTestSupport"],
                    swiftSettings: [.swiftLanguageMode(.v6)]),
        .testTarget(name: "PRReviewAgentTests",
                    dependencies: ["PRReviewAgent", "PRReviewCore", "PRReviewTestSupport",
                                   .product(name: "GraniteAgents", package: "Granite")],
                    swiftSettings: [.swiftLanguageMode(.v6)]),
    ]
)
