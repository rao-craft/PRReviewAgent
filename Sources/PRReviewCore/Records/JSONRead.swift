//  WHAT: GitHub's JSON read into a record's type: a file that does not decode is a fault, quoting the file and the
//        decoder's words, never a refusal (GitAgent wrote it).

import Foundation

enum JSONRead {
    static func decode<T: Decodable>(_ type: T.Type, from data: Data, file: String) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw PRReviewFault("\(file) does not read as \(T.self): \(error)")
        }
    }
}
