@testable import MiniSim
import XCTest

final class DeviceShutdownTests: XCTestCase {
  private struct TestError: LocalizedError {
    let errorDescription: String?
  }

  private var shellStub: ShellStub!
  private let savedAndroidHome = UserDefaults.standard.androidHome

  override func setUp() {
    super.setUp()
    shellStub = ShellStub()
    AppleUtils.shell = shellStub
    ADB.shell = shellStub
    UserDefaults.standard.androidHome = "/mock/android/sdk"
  }

  override func tearDown() {
    UserDefaults.standard.androidHome = savedAndroidHome
    AppleUtils.shell = Shell()
    ADB.shell = Shell()
    shellStub.tearDown()
    super.tearDown()
  }

  private func simulator(identifier: String? = "SIM-UDID-123", booted: Bool = true) -> Device {
    Device(
      name: "iPhone 17",
      version: "iOS 26.0",
      identifier: identifier,
      booted: booted,
      platform: .ios,
      type: .virtual
    )
  }

  private func emulator(identifier: String? = "emulator-5554", booted: Bool = true) -> Device {
    Device(name: "Pixel_9_API_36", identifier: identifier, booted: booted, platform: .android, type: .virtual)
  }

  /// `Device` actions assert they run off the main thread.
  private func onBackgroundThread(_ block: @escaping () throws -> Void) throws {
    var result: Result<Void, Error> = .success(())
    let done = DispatchSemaphore(value: 0)
    DispatchQueue.global().async {
      result = Result { try block() }
      done.signal()
    }
    done.wait()
    try result.get()
  }

  func testSimulatorShutdownRunsSimctl() throws {
    try onBackgroundThread { try self.simulator().shutdown() }

    XCTAssertEqual(shellStub.lastExecutedCommand, DeviceConstants.xcrun)
    XCTAssertEqual(shellStub.lastPassedArguments, ["simctl", "shutdown", "SIM-UDID-123"])
  }

  func testSimulatorShutdownIgnoresAlreadyShutdownError() {
    shellStub.mockedExecute = { _, _ in throw TestError(errorDescription: DeviceConstants.deviceShutdownError) }

    XCTAssertNoThrow(try onBackgroundThread { try self.simulator().shutdown() })
  }

  func testSimulatorShutdownRethrowsOtherErrors() {
    shellStub.mockedExecute = { _, _ in throw TestError(errorDescription: "Invalid device") }

    XCTAssertThrowsError(try onBackgroundThread { try self.simulator().shutdown() }) { error in
      XCTAssertEqual(error.localizedDescription, "Invalid device")
    }
  }

  func testShutdownThrowsWithoutIdentifier() {
    for device in [simulator(identifier: nil), emulator(identifier: nil)] {
      XCTAssertThrowsError(try onBackgroundThread { try device.shutdown() }) { error in
        XCTAssertEqual(error as? DeviceError, .deviceNotFound)
      }
    }
  }

  func testEmulatorShutdownRunsEmuKill() throws {
    try onBackgroundThread { try self.emulator().shutdown() }

    XCTAssertEqual(shellStub.lastExecutedCommand, "/mock/android/sdk/platform-tools/adb")
    XCTAssertEqual(shellStub.lastPassedArguments, ["-s", "emulator-5554", "emu", "kill"])
  }

  func testDeletingBootedEmulatorShutsItDownFirst() throws {
    var calls: [[String]] = []
    shellStub.mockedExecute = { command, arguments in
      calls.append([command] + arguments)
      return ""
    }

    try onBackgroundThread { try self.emulator().delete() }

    XCTAssertEqual(calls, [
      ["/mock/android/sdk/platform-tools/adb", "-s", "emulator-5554", "emu", "kill"],
      ["/mock/android/sdk/cmdline-tools/latest/bin/avdmanager", "delete", "avd", "-n", "Pixel_9_API_36"]
    ])
  }

  func testShutdownRejectsPhysicalDevices() {
    for platform in [Platform.ios, .android] {
      let device = Device(name: "Phone", identifier: "PHYSICAL", booted: true, platform: platform, type: .physical)
      XCTAssertThrowsError(try ActionExecutor.perform(.shutdown, on: device, itemName: "")) { error in
        XCTAssertEqual(error as? DeviceError, .unsupportedAction)
      }
    }
  }

  func testSubmenuShowsShutdownOnlyForBootedVirtualDevices() {
    let menu = Menu(footerItems: [])
    for device in [simulator(), emulator()] {
      let booted = menu.submenu(for: device)
      XCTAssertEqual(booted.item(withTag: SubMenuItems.Tags.shutdown.rawValue)?.title, "Shutdown")

      let delete = booted.item(withTag: SubMenuItems.Tags.delete.rawValue)
      XCTAssertEqual(delete?.title, "Delete")
      XCTAssertEqual(
        delete?.attributedTitle?.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor,
        .systemRed
      )

      var shutDown = device
      shutDown.booted = false
      XCTAssertNil(menu.submenu(for: shutDown).item(withTag: SubMenuItems.Tags.shutdown.rawValue))
    }
  }

  func testPhysicalDevicesHaveNoShutdown() {
    for platform in [Platform.ios, .android] {
      let tags = SubMenuItems.groups(platform: platform, deviceType: .physical).flatMap(\.actions).map(\.tag)
      XCTAssertFalse(tags.contains(.shutdown))
    }
  }

  func testTagRawValuesAreStable() {
    XCTAssertEqual(SubMenuItems.Tags.copyName.rawValue, 100)
    XCTAssertEqual(SubMenuItems.Tags.delete.rawValue, 106)
    XCTAssertEqual(SubMenuItems.Tags.localFiles.rawValue, 109)
    XCTAssertEqual(SubMenuItems.Tags.shutdown.rawValue, 110)
    XCTAssertEqual(SubMenuItems.Tags.customCommand.rawValue, 200)
  }
}
