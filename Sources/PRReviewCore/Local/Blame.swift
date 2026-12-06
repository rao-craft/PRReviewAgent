//  WHAT: `git blame --porcelain` read: each line's origin commit and its line there, grouped into runs of one commit,
//        with the author, author time and summary the porcelain header gives. Boundary lines (outside the range asked)
//        are skipped.

import Foundation

public enum Blame {
    /// A run of consecutive final lines one commit wrote.
    public struct Run: Codable, Sendable, Equatable {
        public var commit: String
        /// Final line numbers, first and last.
        public var line: Int
        public var end: Int
        public var author: String
        /// Seconds since 1970, as the porcelain says it.
        public var time: Int
        public var summary: String

        public init(commit: String, line: Int, end: Int, author: String, time: Int, summary: String) {
            self.commit = commit; self.line = line; self.end = end; self.author = author; self.time = time; self.summary = summary
        }
    }

    public static func parse(_ output: String) -> [Run] {
        struct Header { var author = ""; var time = 0; var summary = ""; var boundary = false }
        var headers: [String: Header] = [:]
        var lines: [(commit: String, final: Int)] = []
        var current: (commit: String, final: Int)?
        let head = try? NSRegularExpression(pattern: #"^([0-9a-f]{40}) ([0-9]+) ([0-9]+)( [0-9]+)?$"#)
        for raw in output.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw)
            if line.hasPrefix("\t") {
                if let current { lines.append(current) }
                current = nil
                continue
            }
            if let head, let match = head.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let shaRange = Range(match.range(at: 1), in: line), let finalRange = Range(match.range(at: 3), in: line) {
                let sha = String(line[shaRange])
                current = (sha, Int(line[finalRange]) ?? 0)
                if headers[sha] == nil { headers[sha] = Header() }
                continue
            }
            guard let sha = current?.commit else { continue }
            if line.hasPrefix("author ") { headers[sha]?.author = String(line.dropFirst(7)) }
            else if line.hasPrefix("author-time ") { headers[sha]?.time = Int(line.dropFirst(12)) ?? 0 }
            else if line.hasPrefix("summary ") { headers[sha]?.summary = String(line.dropFirst(8)) }
            else if line == "boundary" { headers[sha]?.boundary = true }
        }
        var runs: [Run] = []
        for (commit, final) in lines.sorted(by: { $0.final < $1.final }) {
            guard let header = headers[commit], !header.boundary else { continue }
            if let last = runs.last, last.commit == commit, last.end + 1 == final {
                runs[runs.count - 1].end = final
            } else {
                runs.append(Run(commit: commit, line: final, end: final, author: header.author, time: header.time, summary: header.summary))
            }
        }
        return runs
    }
}
