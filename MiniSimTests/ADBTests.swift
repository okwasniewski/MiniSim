import XCTest

@testable import MiniSim

final class ADBTests: XCTestCase {
  var shellStub: ShellStub!

  class FileManagerStub: FileManager {
    override func fileExists(atPath path: String) -> Bool {
      true
    }
  }

  class FileManagerEmptyStub: FileManager {
    override func fileExists(atPath path: String) -> Bool {
      false
    }
  }

  let savedAndroidHome = UserDefaults.standard.androidHome
  let defaultHomePath = "/Users/\(NSUserName())/Library/Android/sdk"

  override func setUp() {
    super.setUp()
    shellStub = ShellStub()
    ADB.shell = shellStub
    UserDefaults.standard.removeObject(forKey: UserDefaults.Keys.androidHome)
  }

  override func tearDown() {
    UserDefaults.standard.androidHome = savedAndroidHome
    shellStub.tearDown()
    super.tearDown()
  }

  func testGetAndroidHome() throws {
    let androidHome = try ADB.getAndroidHome()

    XCTAssertEqual(androidHome, defaultHomePath)

    UserDefaults.standard.androidHome = "customAndroidHome"
    let customAndroidHome = try ADB.getAndroidHome()

    XCTAssertEqual(
      customAndroidHome,
      "customAndroidHome",
      "Setting custom androidHome overrides default one"
    )
  }

  func testCheckAndroidHome() throws {
    let output = try ADB.checkAndroidHome(
      path: defaultHomePath,
      fileManager: FileManagerStub()
    )
    XCTAssertEqual(output, true)
    XCTAssertEqual(shellStub.lastExecutedCommand, defaultHomePath + "/emulator/emulator")
    XCTAssertEqual(shellStub.lastPassedArguments, ["-list-avds"])

    XCTAssertThrowsError(
      try ADB.checkAndroidHome(
        path: defaultHomePath,
        fileManager: FileManagerEmptyStub()
      )
    )
  }

  func testGetUtilPaths() throws {
    let adbPath = try ADB.getAdbPath()
    let avdPath = try ADB.getAvdPath()

    XCTAssertEqual(
      adbPath,
      defaultHomePath + "/platform-tools/adb"
    )
    XCTAssertEqual(
      avdPath,
      defaultHomePath + "/cmdline-tools/latest/bin/avdmanager"
    )
  }

  func testRunningEmulators() throws {
    shellStub.mockedExecute = { _, arguments, _ in
      switch arguments {
      case ["devices"]:
        return """
          List of devices attached
          emulator-5554    device
          emulator-5556    device
          R58M123          device
          """
      case ["-s", "emulator-5554", "emu", "avd", "name"]:
        return "Pixel_XL_API_32\nOK"
      case ["-s", "emulator-5556", "emu", "avd", "name"]:
        return "Pixel_9_API_37\nOK"
      default:
        XCTFail("Unexpected arguments: \(arguments)")
        return ""
      }
    }

    let emulators = try ADB.runningEmulators()

    XCTAssertEqual(emulators, ["Pixel_XL_API_32": "emulator-5554", "Pixel_9_API_37": "emulator-5556"])
  }

  func testIsAccesibilityOn() throws {
    var isA11yOn: Bool
    isA11yOn = ADB.isAccesibilityOn(deviceId: "emulator-5544")
    XCTAssertFalse(isA11yOn)

    shellStub.mockedExecute = { _, _, _ in
      "com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService"
    }
    isA11yOn = ADB.isAccesibilityOn(deviceId: "emulator-5544")
    XCTAssertTrue(isA11yOn)
  }

  func testToggle11y() {
    UserDefaults.standard.androidHome = "adbPath"

    ADB.toggleAccesibility(deviceId: "emulator-5544")

    XCTAssertEqual(shellStub.lastExecutedCommand, "adbPath/platform-tools/adb")
    XCTAssertEqual(
      shellStub.lastPassedArguments,
      ["-s", "emulator-5544", "shell", "settings", "put", "secure", "enabled_accessibility_services", ADB.talkbackOn]
    )
  }

  func testSendTextQuotesForDeviceShell() throws {
    let device = Device(name: "Pixel", identifier: "emulator-5554", booted: true, platform: .android, type: .virtual)

    try ADB.sendText(device: device, text: "it's $HOME")

    XCTAssertEqual(
      shellStub.lastPassedArguments,
      ["-s", "emulator-5554", "shell", "input", "text", "'it'\"'\"'s%s$HOME'"]
    )
  }

  func testPushWithSpacesPassesFullArguments() throws {
    var calls: [(command: String, arguments: [String], path: String)] = []
    shellStub.mockedExecute = { command, arguments, path in
      calls.append((command: command, arguments: arguments, path: path))
      return ""
    }

    let device = Device(
      name: "Pixel",
      version: "14",
      identifier: "emulator-5554",
      booted: true,
      platform: .android,
      type: .virtual
    )
    let sourcePath = "/Users/jki/Downloads/ai assistants.jpg"
    let destinationPath = "/sdcard/Download/backup mahdi/ai assistants.jpg"

    try ADB.push(device: device, sourcePath: sourcePath, destinationPath: destinationPath)

    XCTAssertEqual(calls.count, 2)
    XCTAssertEqual(
      calls[0].arguments,
      ["-s", "emulator-5554", "shell", "mkdir", "-p", "'/sdcard/Download/backup mahdi'"]
    )
    XCTAssertEqual(
      calls[1].arguments,
      ["-s", "emulator-5554", "push", sourcePath, destinationPath]
    )
  }
}
