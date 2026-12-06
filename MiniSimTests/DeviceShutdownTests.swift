@testable import MiniSim
import XCTest

final class DeviceShutdownTests: XCTestCase {
  private struct TestError: LocalizedError {
    let description: String

    var errorDescription: String? {
      description
    }
  }

  private var shellStub: ShellStub!
  private let savedAndroidHome = UserDefaults.standard.androidHome

  override func setUp() {
    super.setUp()
    shellStub = ShellStub()
    UserDefaults.standard.androidHome = "/mock/android/sdk"
  }

  override func tearDown() {
    UserDefaults.standard.androidHome = savedAndroidHome
    shellStub.tearDown()
    super.tearDown()
  }

  private func makeDevice(
    name: String = "iPhone 17",
    identifier: String? = "SIM-UDID-123",
    booted: Bool = true,
    platform: Platform = .ios,
    type: DeviceType = .virtual
  ) -> Device {
    Device(
      name: name,
      version: platform == .ios ? "iOS 26.0" : nil,
      identifier: identifier,
      booted: booted,
      platform: platform,
      type: type
    )
  }

  private func runOnBackgroundThread(_ block: @escaping () throws -> Void) throws {
    let semaphore = DispatchSemaphore(value: 0)
    var thrownError: Error?

    DispatchQueue.global().async {
      do {
        try block()
      } catch {
        thrownError = error
      }
      semaphore.signal()
    }

    semaphore.wait()
    if let thrownError {
      throw thrownError
    }
  }

  // MARK: - IOSDeviceService

  func testIOSShutdownDeviceExecutesSimctlShutdown() throws {
    let service = IOSDeviceService(device: makeDevice())
    service.shell = shellStub

    try runOnBackgroundThread {
      try service.shutdownDevice()
    }

    XCTAssertEqual(shellStub.lastExecutedCommand, DeviceConstants.ProcessPaths.xcrun.rawValue)
    XCTAssertEqual(shellStub.lastPassedArguments, ["simctl", "shutdown", "SIM-UDID-123"])
  }

  func testIOSShutdownDeviceIgnoresAlreadyShutdownError() {
    let service = IOSDeviceService(device: makeDevice())
    service.shell = shellStub
    shellStub.mockedExecute = { _, _, _ in
      throw TestError(description: DeviceConstants.deviceShutdownError)
    }

    XCTAssertNoThrow(
      try runOnBackgroundThread {
        try service.shutdownDevice()
      }
    )
  }

  func testIOSShutdownDeviceRethrowsUnexpectedError() {
    let service = IOSDeviceService(device: makeDevice())
    service.shell = shellStub
    shellStub.mockedExecute = { _, _, _ in
      throw TestError(description: "Invalid device")
    }

    XCTAssertThrowsError(
      try runOnBackgroundThread {
        try service.shutdownDevice()
      }
    ) { error in
      XCTAssertEqual(error.localizedDescription, "Invalid device")
    }
  }

  func testIOSShutdownDeviceThrowsWhenIdentifierMissing() {
    let service = IOSDeviceService(device: makeDevice(identifier: nil))
    service.shell = shellStub

    XCTAssertThrowsError(
      try runOnBackgroundThread {
        try service.shutdownDevice()
      }
    ) { error in
      XCTAssertEqual(error as? DeviceError, .deviceNotFound)
    }
  }

  // MARK: - AndroidDeviceService

  func testAndroidShutdownDeviceExecutesAdbEmuKill() throws {
    let device = makeDevice(name: "Pixel_9_API_36", identifier: "emulator-5554", platform: .android)
    let service = AndroidDeviceService(device: device)
    service.shell = shellStub

    try runOnBackgroundThread {
      try service.shutdownDevice()
    }

    XCTAssertEqual(shellStub.lastExecutedCommand, "/mock/android/sdk/platform-tools/adb")
    XCTAssertEqual(shellStub.lastPassedArguments, ["-s", "emulator-5554", "emu", "kill"])
  }

  func testAndroidShutdownDeviceThrowsWhenIdentifierMissing() {
    let device = makeDevice(name: "Pixel_9_API_36", identifier: nil, platform: .android)
    let service = AndroidDeviceService(device: device)
    service.shell = shellStub

    XCTAssertThrowsError(
      try runOnBackgroundThread {
        try service.shutdownDevice()
      }
    ) { error in
      XCTAssertEqual(error as? DeviceError, .deviceNotFound)
    }
  }

  func testAndroidDeleteBootedDeviceShutsDownBeforeDeleting() throws {
    var calls: [(command: String, arguments: [String])] = []
    shellStub.mockedExecute = { command, arguments, _ in
      calls.append((command: command, arguments: arguments))
      return ""
    }

    let device = makeDevice(name: "Pixel_9_API_36", identifier: "emulator-5554", platform: .android)
    let service = AndroidDeviceService(device: device)
    service.shell = shellStub

    try runOnBackgroundThread {
      try service.deleteDevice()
    }

    XCTAssertEqual(calls.count, 2)
    XCTAssertEqual(calls[0].command, "/mock/android/sdk/platform-tools/adb")
    XCTAssertEqual(calls[0].arguments, ["-s", "emulator-5554", "emu", "kill"])
    XCTAssertEqual(
      calls[1].command,
      "/mock/android/sdk/cmdline-tools/latest/bin/avdmanager delete avd -n \"Pixel_9_API_36\""
    )
  }

  // MARK: - ShutdownAction

  func testShutdownActionSkipsQuestionDialog() {
    let action = ShutdownAction(device: makeDevice())
    XCTAssertFalse(action.showQuestionDialog())
  }

  func testShutdownActionRejectsPhysicalDevices() {
    let iosPhysical = makeDevice(name: "iPhone", identifier: "PHYSICAL-IOS", platform: .ios, type: .physical)
    let androidPhysical = makeDevice(
      name: "Pixel 9",
      identifier: "PHYSICAL-ANDROID",
      platform: .android,
      type: .physical
    )

    XCTAssertThrowsError(try ShutdownAction(device: iosPhysical).execute()) { error in
      XCTAssertTrue(error is UnsupportedActionError)
    }
    XCTAssertThrowsError(try ShutdownAction(device: androidPhysical).execute()) { error in
      XCTAssertTrue(error is UnsupportedActionError)
    }
  }

  // MARK: - SubMenu Visibility

  func testShutdownMenuItemVisibilityForIOSSimulator() {
    let menu = Menu()
    let items = SubMenuItems.items(platform: .ios, deviceType: .virtual)

    let bootedMenu = menu.createActionsSubMenu(
      for: items,
      isDeviceBooted: true,
      callback: #selector(NSObject.description)
    )
    let shutdownItem = bootedMenu.first { $0.tag == SubMenuItems.Tags.shutdown.rawValue }
    XCTAssertEqual(shutdownItem?.title, "Shutdown")
    let deleteItem = bootedMenu.first { $0.tag == SubMenuItems.Tags.delete.rawValue }
    XCTAssertEqual(deleteItem?.title, "Delete")
    XCTAssertEqual(
      deleteItem?.attributedTitle?.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor,
      .systemRed
    )

    let stoppedMenu = menu.createActionsSubMenu(
      for: items,
      isDeviceBooted: false,
      callback: #selector(NSObject.description)
    )
    XCTAssertNil(stoppedMenu.first { $0.tag == SubMenuItems.Tags.shutdown.rawValue })
  }

  func testShutdownMenuItemVisibilityForAndroidEmulator() {
    let menu = Menu()
    let items = SubMenuItems.items(platform: .android, deviceType: .virtual)

    let bootedMenu = menu.createActionsSubMenu(
      for: items,
      isDeviceBooted: true,
      callback: #selector(NSObject.description)
    )
    let shutdownItem = bootedMenu.first { $0.tag == SubMenuItems.Tags.shutdown.rawValue }
    XCTAssertEqual(shutdownItem?.title, "Shutdown")
    let deleteItem = bootedMenu.first { $0.tag == SubMenuItems.Tags.delete.rawValue }
    XCTAssertEqual(deleteItem?.title, "Delete")
    XCTAssertEqual(
      deleteItem?.attributedTitle?.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor,
      .systemRed
    )

    let stoppedMenu = menu.createActionsSubMenu(
      for: items,
      isDeviceBooted: false,
      callback: #selector(NSObject.description)
    )
    XCTAssertNil(stoppedMenu.first { $0.tag == SubMenuItems.Tags.shutdown.rawValue })
  }

  func testShutdownMenuItemNotPresentForPhysicalDevices() {
    let iosPhysicalItems = SubMenuItems.items(platform: .ios, deviceType: .physical)
      .compactMap { $0 as? SubMenuActionItem }
    let androidPhysicalItems = SubMenuItems.items(platform: .android, deviceType: .physical)
      .compactMap { $0 as? SubMenuActionItem }

    XCTAssertFalse(iosPhysicalItems.contains { $0.tag == SubMenuItems.Tags.shutdown.rawValue })
    XCTAssertFalse(androidPhysicalItems.contains { $0.tag == SubMenuItems.Tags.shutdown.rawValue })
  }

  func testExistingSubMenuTagRawValuesUnchanged() {
    XCTAssertEqual(SubMenuItems.Tags.copyName.rawValue, 100)
    XCTAssertEqual(SubMenuItems.Tags.delete.rawValue, 106)
    XCTAssertEqual(SubMenuItems.Tags.localFiles.rawValue, 109)
    XCTAssertEqual(SubMenuItems.Tags.shutdown.rawValue, 110)
    XCTAssertEqual(SubMenuItems.Tags.customCommand.rawValue, 200)
  }
}
