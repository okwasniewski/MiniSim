@testable import MiniSim
import XCTest

class DeviceDiscoveryTests: XCTestCase {
  var androidDiscovery: AndroidDeviceDiscovery!
  var iosDiscovery: IOSDeviceDiscovery!
  var shellStub: ShellStub!

  override func setUp() {
    super.setUp()
    shellStub = ShellStub()
    androidDiscovery = AndroidDeviceDiscovery()
    androidDiscovery.shell = shellStub
    iosDiscovery = IOSDeviceDiscovery()
    iosDiscovery.shell = shellStub
  }

  override func tearDown() {
    shellStub.tearDown()
    super.tearDown()
  }

  // Android Tests
  func testAndroidDeviceDiscoveryCommands() throws {
    shellStub.mockedExecute = { command, arguments, _ in
      if command.hasSuffix("adb") {
        XCTAssertEqual(arguments, ["devices", "-l"])
        return "mock adb output"
      }
      if command.hasSuffix("emulator") {
        XCTAssertEqual(arguments, ["-list-avds"])
        return "mock emulator output"
      }
      XCTFail("Unexpected command: \(command)")
      return ""
    }

    _ = try androidDiscovery.getDevices(type: .physical)
    _ = try androidDiscovery.getDevices(type: .virtual)

    XCTAssertTrue(shellStub.lastExecutedCommand.hasSuffix("emulator"))
  }

  // iOS Tests
  func testIOSDeviceDiscoveryCommands() throws {
    var calls: [[String]] = []
    shellStub.mockedExecute = { command, arguments, _ in
      XCTAssertEqual(command, DeviceConstants.xcrun)
      calls.append(arguments)
      return arguments.contains("simctl") ? #"{"devices": {}}"# : ""
    }

    XCTAssertEqual(try iosDiscovery.getDevices(type: .physical), [])
    XCTAssertEqual(try iosDiscovery.getDevices(type: .virtual), [])

    XCTAssertEqual(calls.count, 2)
    XCTAssertEqual(Array(calls[0].prefix(4)), ["devicectl", "list", "devices", "-j"])
    XCTAssertEqual(calls[0].count, 5, "JSON output path must be a separate argument")
    XCTAssertEqual(calls[1], ["simctl", "list", "devices", "available", "-j"])
  }
}
