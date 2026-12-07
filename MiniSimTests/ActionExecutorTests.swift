@testable import MiniSim
import XCTest

class ActionExecutorTests: XCTestCase {
  func testAndroidOnlyActionsThrowOnIOS() {
    let device = Device(name: "iPhone", identifier: "uuid", platform: .ios, type: .virtual)

    for tag in [SubMenuItems.Tags.noAudio, .toggleA11y, .paste, .logcat] {
      XCTAssertThrowsError(try ActionExecutor.perform(tag, on: device, itemName: "")) { error in
        XCTAssertEqual(error as? DeviceError, .unsupportedAction)
      }
    }
  }

  func testLocalFilesThrowsOnAndroid() {
    let device = Device(name: "Pixel", identifier: "emulator-5554", platform: .android, type: .virtual)

    XCTAssertThrowsError(try ActionExecutor.perform(.localFiles, on: device, itemName: "")) { error in
      XCTAssertEqual(error as? DeviceError, .unsupportedAction)
    }
  }
}

class SubMenuItemsTests: XCTestCase {
  func testVisibilityDependsOnBootState() {
    let needsBooted = SubMenuAction(tag: .paste, title: "", symbol: "", needBootedDevice: true)
    let boots = SubMenuAction(tag: .coldBoot, title: "", symbol: "", bootsDevice: true)
    let always = SubMenuAction(tag: .copyName, title: "", symbol: "")

    XCTAssertTrue(needsBooted.isVisible(deviceBooted: true))
    XCTAssertFalse(needsBooted.isVisible(deviceBooted: false))
    XCTAssertFalse(boots.isVisible(deviceBooted: true))
    XCTAssertTrue(boots.isVisible(deviceBooted: false))
    XCTAssertTrue(always.isVisible(deviceBooted: true))
    XCTAssertTrue(always.isVisible(deviceBooted: false))
  }

  func testCustomCommandAction() {
    let command = Command(name: "Run", command: "echo", icon: "star", platform: .ios, needBootedDevice: true)

    let action = SubMenuAction(command: command)

    XCTAssertEqual(action.tag, .customCommand)
    XCTAssertEqual(action.title, "Run")
    XCTAssertEqual(action.symbol, "star")
    XCTAssertTrue(action.needBootedDevice)
    XCTAssertFalse(action.bootsDevice)
  }
}
