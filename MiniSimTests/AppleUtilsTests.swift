@testable import MiniSim
import XCTest

class MockNSWorkspace: NSWorkspace {
  var mockRunningApplications: [NSRunningApplication] = []

  override var runningApplications: [NSRunningApplication] {
    mockRunningApplications
  }
}

class MockNSRunningApplication: NSRunningApplication {
  let mockBundleIdentifier: String?

  init(bundleIdentifier: String?) {
    self.mockBundleIdentifier = bundleIdentifier
    super.init()
  }

  override var bundleIdentifier: String? {
    mockBundleIdentifier
  }
}

class AppleUtilsTests: XCTestCase {
  var shellStub: ShellStub!
  var mockWorkspace: MockNSWorkspace!

  override func setUp() {
    super.setUp()
    shellStub = ShellStub()

    mockWorkspace = MockNSWorkspace()
    AppleUtils.shell = shellStub
    AppleUtils.workspace = mockWorkspace
  }

  override func tearDown() {
    shellStub.tearDown()
    AppleUtils.fileExists = { FileManager.default.fileExists(atPath: $0) }
    super.tearDown()
  }

  func testClearDerivedData() {
    let expectation = self.expectation(description: "Completion handler called")

    shellStub.mockedExecute = { command, _, _ in
      if command.contains("du -sh") {
        return "100M    \(DeviceConstants.derivedDataLocation)"
      }
      return ""
    }

    AppleUtils.clearDerivedData { amountCleared, error in
      XCTAssertEqual(amountCleared, "100M")
      XCTAssertNil(error)
      expectation.fulfill()
    }

    waitForExpectations(timeout: 5, handler: nil)

    XCTAssertTrue(shellStub.lastExecutedCommand.contains("rm -rf"))
    XCTAssertTrue(shellStub.lastExecutedCommand.contains(DeviceConstants.derivedDataLocation))
  }

  func testClearDerivedDataWithError() {
    let expectation = self.expectation(description: "Completion handler called")

    shellStub.mockedExecute = { _, _, _ in
      throw NSError(domain: "TestError", code: 1, userInfo: nil)
    }

    AppleUtils.clearDerivedData { amountCleared, error in
      XCTAssertEqual(amountCleared, "")
      XCTAssertNotNil(error)
      expectation.fulfill()
    }

    waitForExpectations(timeout: 5, handler: nil)
  }

  private let developerDir = "/Applications/Xcode.app/Contents/Developer"
  private let simulatorPath = "/Applications/Xcode.app/Contents/Developer/Applications/Simulator.app"
  private let deviceHubPath = "/Applications/Xcode.app/Contents/Applications/DeviceHub.app"

  private func stubXcode(installedApp: String?) {
    shellStub.mockedExecute = { [developerDir] command, _, _ in
      command == DeviceConstants.ProcessPaths.xcodeSelect.rawValue ? developerDir : ""
    }
    AppleUtils.fileExists = { $0 == installedApp }
  }

  func testLaunchSimulatorAppWhenNotRunning() {
    let uuid = "test-uuid"
    mockWorkspace.mockRunningApplications = []
    stubXcode(installedApp: simulatorPath)

    XCTAssertNoThrow(try AppleUtils.launchSimulatorApp(uuid: uuid))

    XCTAssertEqual(shellStub.lastExecutedCommand, "\(simulatorPath)/Contents/MacOS/Simulator")
    XCTAssertEqual(shellStub.lastPassedArguments, ["--args", "-CurrentDeviceUDID", uuid])
  }

  func testLaunchSimulatorAppWhenAlreadyRunning() {
    mockWorkspace.mockRunningApplications = [MockNSRunningApplication(bundleIdentifier: "com.apple.iphonesimulator")]
    stubXcode(installedApp: simulatorPath)

    XCTAssertNoThrow(try AppleUtils.launchSimulatorApp(uuid: "test-uuid"))

    XCTAssertEqual(
      shellStub.lastExecutedCommand,
      DeviceConstants.ProcessPaths.xcodeSelect.rawValue,
      "Should not launch Simulator.app again when it is already running"
    )
  }

  func testLaunchSimulatorAppDeepLinksIntoDeviceHub() {
    let uuid = "test-uuid"
    mockWorkspace.mockRunningApplications = []
    stubXcode(installedApp: deviceHubPath)

    XCTAssertNoThrow(try AppleUtils.launchSimulatorApp(uuid: uuid))

    XCTAssertEqual(shellStub.lastExecutedCommand, DeviceConstants.ProcessPaths.open.rawValue)
    XCTAssertEqual(shellStub.lastPassedArguments, ["-a", deviceHubPath, "devices://device/open?id=\(uuid)"])
  }

  func testLaunchSimulatorAppDeepLinksWhenDeviceHubAlreadyRunning() {
    let uuid = "other-uuid"
    mockWorkspace.mockRunningApplications = [MockNSRunningApplication(bundleIdentifier: "com.apple.dt.Devices")]
    stubXcode(installedApp: deviceHubPath)

    XCTAssertNoThrow(try AppleUtils.launchSimulatorApp(uuid: uuid))

    XCTAssertEqual(shellStub.lastPassedArguments, ["-a", deviceHubPath, "devices://device/open?id=\(uuid)"])
  }

  func testLaunchSimulatorAppOpensDeviceHubWithoutDeepLinkWhenUuidIsEmpty() {
    mockWorkspace.mockRunningApplications = []
    stubXcode(installedApp: deviceHubPath)

    XCTAssertNoThrow(try AppleUtils.launchSimulatorApp(uuid: ""))

    XCTAssertEqual(shellStub.lastPassedArguments, ["-a", deviceHubPath])
  }

  func testSimulatorAppPrefersSimulatorOverDeviceHub() {
    AppleUtils.fileExists = { _ in true }

    XCTAssertEqual(AppleUtils.simulatorApp(developerDir: developerDir), .simulator(path: simulatorPath))
  }

  func testLaunchSimulatorAppThrowsWhenNoSimulatorAppInstalled() {
    mockWorkspace.mockRunningApplications = []
    stubXcode(installedApp: nil)

    XCTAssertThrowsError(try AppleUtils.launchSimulatorApp(uuid: "test-uuid")) { error in
      XCTAssertEqual(error as? DeviceError, DeviceError.xcodeError)
    }
  }

  func testLaunchSimulatorAppWithXcodeError() {
    shellStub.mockedExecute = { _, _, _ in
      throw DeviceError.xcodeError
    }

    XCTAssertThrowsError(try AppleUtils.launchSimulatorApp(uuid: "test-uuid")) { error in
      XCTAssertEqual(error as? DeviceError, DeviceError.xcodeError)
    }
  }
}
