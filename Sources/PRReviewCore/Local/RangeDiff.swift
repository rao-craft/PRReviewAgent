//  WHAT: G4's `git range-diff --no-color --creation-factor=60 M..H M'..A` read: each pair line
//        (`k:  <abbr> <mark> l:  <abbr> <subject>`) with its abbreviations mapped to full shas by prefix among the two
//        known commit lists, and the indented block under a `!` pair kept as its interdiff.

import Foundation

public struct RangeDiff: Codable, Sendable, Equatable {
    public struct Pair: Codable, Sendable, Equatable {
        public var old: String?
        public var new: String?
        public var mark: PairMark
        public var subject: String
        /// The block under a `!` pair, verbatim.
        public var interdiff: String?

        public init(old: String?, new: String?, mark: PairMark, subject: String, interdiff: String? = nil) {
            self.old = old; self.new = new; self.mark = mark; self.subject = subject; self.interdiff = interdiff
        }
    }

    public var pairs: [Pair]

    public init(pairs: [Pair]) { self.pairs = pairs }

    /// `output` read against the old range's commits and the new range's, by full sha.
    public static func parse(_ output: String, old: [String], new: [String]) throws -> RangeDiff {
        let regex = try NSRegularExpression(pattern: #"^\s*([0-9]+|-):\s+([0-9a-f]+|-+)\s+([<>!=])\s+([0-9]+|-):\s+([0-9a-f]+|-+)\s?(.*)$"#)
        var pairs: [Pair] = []
        var block: [String] = []
        func closeBlock() {
            if !block.isEmpty, let last = pairs.indices.last, pairs[last].mark == .changed {
                while block.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { block.removeLast() }
                pairs[last].interdiff = block.joined(separator: "\n")
            }
            block = []
        }
        for raw in output.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw)
            if let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) {
                closeBlock()
                func group(_ index: Int) -> String { Range(match.range(at: index), in: line).map { String(line[$0]) } ?? "" }
                let mark: PairMark
                switch group(3) {
                case "<": mark = .dropped
                case ">": mark = .added
                case "!": mark = .changed
                default: mark = .same
                }
                let oldSha = full(group(2), among: old)
                let newSha = full(group(5), among: new)
                if group(2).first != "-", oldSha == nil { throw PRReviewFault("range-diff named \(group(2)), which is no commit of the old range") }
                if group(5).first != "-", newSha == nil { throw PRReviewFault("range-diff named \(group(5)), which is no commit of the new range") }
                pairs.append(Pair(old: oldSha, new: newSha, mark: mark, subject: group(6)))
            } else if !pairs.isEmpty {
                block.append(line)
            }
        }
        closeBlock()
        return RangeDiff(pairs: pairs)
    }

    /// The one sha in `list` that `abbreviation` starts; nil for `-------` or none.
    static func full(_ abbreviation: String, among list: [String]) -> String? {
        guard abbreviation.first != "-" else { return nil }
        let matches = list.filter { $0.hasPrefix(abbreviation) }
        return matches.count == 1 ? matches[0] : nil
    }
}
