@testable import MiniSim
import XCTest

final class ShellTests: XCTestCase {
  private let shell = Shell()

  func testEscapeShellArgumentWithSpaces() {
    let escaped = Shell.escapeShellArgument("ai assistants.jpg")
    XCTAssertEqual(escaped, "'ai assistants.jpg'")
  }

  func testEscapeShellArgumentWithSingleQuote() {
    let escaped = Shell.escapeShellArgument("mahdi's backup")
    XCTAssertEqual(escaped, "'mahdi'\"'\"'s backup'")
  }

  func testExecuteTrimsSingleTrailingNewline() throws {
    XCTAssertEqual(try shell.execute(command: "printf", arguments: ["a\\nb\\n\\n"]), "a\nb\n")
  }

  func testExecutePassesArgumentsVerbatim() throws {
    let argument = "it's $HOME & (a|b) \"q\""
    XCTAssertEqual(try shell.execute(command: "printf %s", arguments: [argument]), argument)
  }

  func testExecuteThrowsWithBothOutputsOnFailure() {
    XCTAssertThrowsError(try shell.execute(command: "echo out; echo err >&2; exit 3")) { error in
      let shellError = error as? ShellError
      XCTAssertEqual(shellError?.exitCode, 3)
      XCTAssertEqual(shellError?.output, "out")
      XCTAssertEqual(shellError?.errorOutput, "err")
      XCTAssertEqual(error.localizedDescription, "err\nout")
    }
  }

  func testExecuteReadsLargeOutputWithoutDeadlock() throws {
    XCTAssertEqual(try shell.execute(command: "head -c 1000000 /dev/zero | tr '\\0' x").count, 1_000_000)
  }

  func testExecuteDoesNotWaitForBackgroundedChildren() throws {
    let start = Date()
    XCTAssertEqual(try shell.execute(command: "echo started; sleep 10 &"), "started")
    XCTAssertLessThan(Date().timeIntervalSince(start), 2)
  }
}
