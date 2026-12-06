//  WHAT: The hashes prreview names things by: sha256 hex for a trail's digest, the git layer's key and a history file's
//        name, and md5 hex for the older form of a files-tab link (`#diff-<32 hex>`).

import CryptoKit
import Foundation

public enum Digest {
    public static func sha256(_ text: String) -> String { sha256(Data(text.utf8)) }

    public static func sha256(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }

    public static func md5(_ text: String) -> String {
        Insecure.MD5.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
