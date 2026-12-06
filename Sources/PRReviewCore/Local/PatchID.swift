//  WHAT: `git patch-id --stable` read: the patch id of the diff it was given on its standard input.

import Foundation

public enum PatchID {
    /// The first patch id the output names; nil for an empty diff.
    public static func parse(_ output: String) -> String? {
        output.split(separator: "\n").first.flatMap { $0.split(separator: " ").first }.map(String.init)
    }
}
