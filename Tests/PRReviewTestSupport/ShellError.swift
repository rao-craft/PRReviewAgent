//  WHAT: A test support command that failed, quoting what it said.

import Foundation

public struct ShellError: Error, CustomStringConvertible {
    public var said: String
    public var description: String { said }
}
