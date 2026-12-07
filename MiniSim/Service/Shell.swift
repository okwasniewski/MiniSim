import Foundation

protocol ShellProtocol {
    @discardableResult func execute(command: String, arguments: [String]) throws -> String
}

extension ShellProtocol {
    @discardableResult func execute(command: String) throws -> String {
        try execute(command: command, arguments: [])
    }
}

struct ShellError: LocalizedError {
    let exitCode: Int32
    let output: String
    let errorOutput: String

    var errorDescription: String? {
        let message = [errorOutput, output].filter { !$0.isEmpty }.joined(separator: "\n")
        return message.isEmpty ? "Command exited with code \(exitCode)" : message
    }
}

final class Shell: ShellProtocol {
    static func escapeShellArgument(_ argument: String) -> String {
        "'" + argument.replacingOccurrences(of: "'", with: "'\"'\"'") + "'"
    }

    @discardableResult func execute(command: String, arguments: [String] = []) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", ([command] + arguments.map(Self.escapeShellArgument)).joined(separator: " ")]
        let output = PipeReader()
        let errorOutput = PipeReader()
        process.standardOutput = output.pipe
        process.standardError = errorOutput.pipe

        try process.run()
        process.waitUntilExit()

        // A backgrounded child (`cmd &`) inherits the pipes and can keep them open
        // long after bash exits, so only wait briefly for EOF.
        let deadline = DispatchTime.now() + .milliseconds(500)
        let result = (output: output.finish(by: deadline), errorOutput: errorOutput.finish(by: deadline))
        guard process.terminationStatus == 0 else {
            throw ShellError(
                exitCode: process.terminationStatus,
                output: result.output,
                errorOutput: result.errorOutput
            )
        }
        return result.output
    }
}

private final class PipeReader {
    let pipe = Pipe()
    private let lock = NSLock()
    private var data = Data()
    private let reachedEnd = DispatchSemaphore(value: 0)

    init() {
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let chunk = handle.availableData
            guard let self else {
                return
            }
            if chunk.isEmpty {
                handle.readabilityHandler = nil
                reachedEnd.signal()
            } else {
                lock.lock()
                data.append(chunk)
                lock.unlock()
            }
        }
    }

    func finish(by deadline: DispatchTime) -> String {
        _ = reachedEnd.wait(timeout: deadline)
        pipe.fileHandleForReading.readabilityHandler = nil
        lock.lock()
        let output = String(bytes: data, encoding: .utf8) ?? ""
        lock.unlock()
        return output.hasSuffix("\n") ? String(output.dropLast()) : output
    }
}
