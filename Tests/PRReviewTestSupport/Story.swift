//  WHAT: The made-up files of the fixture's story: a tide reader, its entries, a README, the mmap and batch bodies that
//        replace the reader's two lines, the entry parser, and the stations file.

import Foundation

enum Story {
    static let reader = [
        "// reader.swift: reads a tide file.", "import Foundation", "", "/// Reads one station's tides.", "struct TideReader {",
        "    let path: String", "    var station = \"\"", "", "    func entries() throws -> [Entry] {",
        "        let data = try Data(contentsOf: URL(fileURLWithPath: path))  // the whole file", "        return parse(data)", "    }", "",
        "    func parse(_ data: Data) -> [Entry] {", "        var out: [Entry] = []",
        "        for line in String(decoding: data, as: UTF8.self).split(separator: \"\\n\") {",
        "            let fields = line.split(separator: \",\")", "            guard fields.count == 3 else { continue }",
        "            out.append(Entry(fields))", "        }", "        return out.sorted { $0.time < $1.time }", "    }", "",
        "    func close() {", "        // nothing to close", "    }", "", "    /// The file's name, for messages.",
        "    var name: String { (path as NSString).lastPathComponent }", "}",
    ]
    static let entries = [
        "// entries.swift: one tide entry.", "import Foundation", "", "struct Entry {", "    var time: Int", "    var height: Double",
        "    static let size = 24", "", "    init(_ fields: [Substring]) {", "        time = Int(fields[0]) ?? 0",
        "        height = Double(fields[1]) ?? 0", "    }", "}", "", "/// The header a tide file starts with.", "struct Header {",
        "    var station: String", "    var unit = \"m\"", "}", "// end of entries.swift",
    ]
    static let readme = ["# tidebook", "", "Reads tide files, one station at a time.", "", "Run `tidebook <file>` to print the tides.", "MIT licensed."]
    static let mmap = [
        "        let handle = try FileHandle(forReadingFrom: URL(fileURLWithPath: path))",
        "        let mapped = try handle.mapWholeFile()  // mmap the tide file",
        "        let mappedText = String(decoding: mapped, as: UTF8.self)", "        var mappedLines = mappedText.split(separator: \"\\n\")",
        "        let mappedHeader = mappedLines.removeFirst()  // the mapped header", "        station = String(mappedHeader)",
        "        var mappedOut: [Entry] = []", "        for mappedLine in mappedLines {",
        "            let mappedFields = mappedLine.split(separator: \",\")", "            guard mappedFields.count == 3 else { continue }",
        "            mappedOut.append(Entry(mappedFields))", "        } // each mapped line", "        mappedOut.sort { $0.time < $1.time }",
        "        let mappedKept = mappedOut.filter { $0.height > 0 }", "        return mappedKept  // mapped",
    ]
    static let batch = [
        "        let file = try FileHandle(forReadingFrom: URL(fileURLWithPath: path))", "        var batchOut: [Entry] = []",
        "        while let batch = try file.read(upToCount: 64 * Entry.size) {", "            if batch.isEmpty { break }",
        "            let batchText = String(decoding: batch, as: UTF8.self)",
        "            for batchLine in batchText.split(separator: \"\\n\") {", "                let batchFields = batchLine.split(separator: \",\")",
        "                if batchFields.count == 1 { station = String(batchLine); continue }",
        "                guard batchFields.count == 3 else { continue }", "                batchOut.append(Entry(batchFields))",
        "            } // each batch line", "        } // each batch of 64", "        batchOut.sort { $0.time < $1.time }",
        "        let batchKept = batchOut.filter { $0.height > 0 }", "        return batchKept  // read in batches",
    ]
    static let parser = [
        "/// Parses each entry of a tide file.", "struct EntryParser {", "    var header: Header", "    var parsed: [Entry] = []",
        "    mutating func parse(_ line: Substring) {", "        let fields = line.split(separator: \",\")",
        "        guard fields.count == 3 else { return }", "        parsed.append(Entry(fields))",
        "        header.entryCount += 1  // count each entry in the header", "    } // parse", "    var count: Int { parsed.count }",
        "} // EntryParser",
    ]
    static let stations = [
        "// stations.swift: the stations' names.", "enum Stations {", "    static let names = [\"Harbor Mouth\", \"North Pier\"]",
        "    static func name(_ id: Int) -> String { names[id] }", "}",
    ]
}
