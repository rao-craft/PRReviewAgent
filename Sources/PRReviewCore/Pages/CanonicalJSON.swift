//  WHAT: The one encoding prreview writes and measures: sorted keys, slashes not escaped, one line. Kept files, digests
//        and the size of an answer are all read off it, so the same evidence gives the same bytes on every Mac.

import Foundation

public enum CanonicalJSON {
    /// `value` encoded canonically.
    public static func data<T: Encodable>(_ value: T) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        do {
            return try encoder.encode(value)
        } catch {
            preconditionFailure("an answer type that does not encode: \(error)")
        }
    }

    /// `value` encoded canonically, as text.
    public static func string<T: Encodable>(_ value: T) -> String { String(decoding: data(value), as: UTF8.self) }

    /// The characters `value` takes, canonically encoded.
    public static func size<T: Encodable>(_ value: T) -> Int { string(value).count }
}
