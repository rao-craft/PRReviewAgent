//  WHAT: The test support's own git: a child with a fixed environment (an empty global config, no system config, fixed
//        names and dates), so the fixture repository and the stand-in store come out the same on every Mac. It is the
//        tests' tool, never prreview's code.

import Foundation

public enum Shell {
    /// Runs `git arguments`; a nonzero exit is an error quoting git.
    @discardableResult
    public static func git(_ arguments: [String], in directory: String? = nil, root: String, date: String? = nil, input: String? = nil,
                           check: Bool = true) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["-c", "init.defaultBranch=main", "-c", "commit.gpgsign=false"] + (directory.map { ["-C", $0] } ?? []) + arguments
        var environment = ["PATH": "/usr/bin:/bin", "GIT_CONFIG_GLOBAL": root + "/gitconfig", "GIT_CONFIG_NOSYSTEM": "1",
                           "GIT_AUTHOR_NAME": "dev-one", "GIT_COMMITTER_NAME": "dev-one", "GIT_AUTHOR_EMAIL": "", "GIT_COMMITTER_EMAIL": "",
                           "HOME": root, "TZ": "UTC", "LC_ALL": "C", "GIT_TERMINAL_PROMPT": "0"]
        if let date { environment["GIT_AUTHOR_DATE"] = date; environment["GIT_COMMITTER_DATE"] = date }
        process.environment = environment
        let out = Pipe(), err = Pipe(), inPipe = Pipe()
        process.standardOutput = out
        process.standardError = err
        process.standardInput = inPipe
        try process.run()
        if let input { inPipe.fileHandleForWriting.write(Data(input.utf8)) }
        try inPipe.fileHandleForWriting.close()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        let complaint = err.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        if check, process.terminationStatus != 0 {
            throw ShellError(said: "git \(arguments.joined(separator: " ")): " + String(decoding: complaint, as: UTF8.self))
        }
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
