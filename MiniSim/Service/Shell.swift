import Foundation
import ShellOut

protocol ShellProtocol {
    @discardableResult func execute(
        command: String,
        arguments: [String],
        atPath: String
    ) throws -> String
}

extension ShellProtocol {
    @discardableResult func execute(
        command: String,
        arguments: [String] = [],
        atPath: String = "."
    ) throws -> String {
        try execute(command: command, arguments: arguments, atPath: atPath)
    }
}

final class Shell: ShellProtocol {
    static func escapeShellArgument(_ argument: String) -> String {
        "'" + argument.replacingOccurrences(of: "'", with: "'\"'\"'") + "'"
    }

    @discardableResult func execute(
        command: String,
        arguments: [String] = [],
        atPath: String = "."
    ) throws -> String {
        let escapedArguments = arguments.map(Self.escapeShellArgument)
        return try shellOut(to: ([command] + escapedArguments).joined(separator: " "), at: atPath)
    }
}
