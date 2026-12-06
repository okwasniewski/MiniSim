//
//  Adb.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 01/02/2023.
//

import Foundation

protocol ADBProtocol {
  static func getAdbPath() throws -> String
  static func getAndroidHome() throws -> String
  static func runningEmulators() throws -> [String: String]
}

final class ADB: ADBProtocol {
  static var shell: ShellProtocol = Shell()

  static let talkbackOn = "com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService"
  static let talkbackOff = "com.android.talkback/com.google.android.marvin.talkback.TalkBackService"

  /// Saved `androidHome` or the Android Studio default, `~/Library/Android/sdk`.
  static func getAndroidHome() throws -> String {
    if let savedAndroidHome = UserDefaults.standard.androidHome, !savedAndroidHome.isEmpty {
      return savedAndroidHome
    }
    guard let library = NSSearchPathForDirectoriesInDomains(.libraryDirectory, .userDomainMask, true).first else {
      throw DeviceError.androidStudioError
    }
    return library + "/Android/sdk"
  }

  static func getAdbPath() throws -> String {
    try getAndroidHome() + "/platform-tools/adb"
  }

  static func getAvdPath() throws -> String {
    try getAndroidHome() + "/cmdline-tools/latest/bin/avdmanager"
  }

  static func getEmulatorPath() throws -> String {
    try getAndroidHome() + "/emulator/emulator"
  }

  /// Checks that `path` exists and points to `ANDROID_HOME`.
  @discardableResult static func checkAndroidHome(
    path: String,
    fileManager: FileManager = .default
  ) throws -> Bool {
    guard fileManager.fileExists(atPath: path) else {
      throw AndroidHomeError.pathNotFound
    }
    do {
      try shell.execute(command: path + "/emulator/emulator", arguments: ["-list-avds"])
    } catch {
      throw AndroidHomeError.pathNotCorrect
    }
    return true
  }

  /// Maps AVD names of running emulators to their adb serials, like `emulator-5554`.
  static func runningEmulators() throws -> [String: String] {
    let serials = try shell.execute(command: getAdbPath(), arguments: ["devices"])
      .components(separatedBy: .newlines)
      .compactMap { $0.match("^emulator-[0-9]+").first?.first }

    var emulators: [String: String] = [:]
    for serial in serials {
      let name = try? adb(serial, "emu", "avd", "name")
        .components(separatedBy: .newlines)
        .first?
        .trimmingCharacters(in: .whitespaces)
      if let name {
        emulators[name] = serial
      }
    }
    return emulators
  }

  static func launchEmulator(name: String, additionalArgs: [String]) throws {
    let parameters = UserDefaults.standard.parameters
      .filter(\.enabled)
      .flatMap { $0.command.split(whereSeparator: \.isWhitespace).map(String.init) }
    do {
      try shell.execute(command: getEmulatorPath(), arguments: ["@\(name)"] + parameters + additionalArgs)
    } catch {
      // Quitting the emulator with Cmd+Q exits with this error.
      if !error.localizedDescription.contains("unexpected system image feature string") {
        throw error
      }
    }
  }

  static func deleteEmulator(_ device: Device) throws {
    if device.booted {
      try shutdownEmulator(serial: device.identifier)
    }
    try shell.execute(command: getAvdPath(), arguments: ["delete", "avd", "-n", device.name])
  }

  static func shutdownEmulator(serial: String?) throws {
    try adb(serial, "emu", "kill")
  }

  static func isAccesibilityOn(deviceId: String) -> Bool {
    let services = try? adb(deviceId, "shell", "settings", "get", "secure", "enabled_accessibility_services")
    return services == talkbackOn
  }

  static func toggleAccesibility(deviceId: String) {
    let value = isAccesibilityOn(deviceId: deviceId) ? talkbackOff : talkbackOn
    _ = try? adb(deviceId, "shell", "settings", "put", "secure", "enabled_accessibility_services", value)
  }

  static func sendText(device: Device, text: String) throws {
    // `input text` reads %s as a space.
    let text = text.replacingOccurrences(of: " ", with: "%s")
    try adb(device.identifier, "shell", "input", "text", Shell.escapeShellArgument(text))
  }

  static func push(device: Device, sourcePath: String, destinationPath: String) throws {
    let destinationDirectory = URL(fileURLWithPath: destinationPath, isDirectory: false)
      .deletingLastPathComponent()
      .path
    try adb(device.identifier, "shell", "mkdir", "-p", Shell.escapeShellArgument(destinationDirectory))
    try adb(device.identifier, "push", sourcePath, destinationPath)
  }

  static func broadcastMediaScan(device: Device, path: String) throws {
    try adb(
      device.identifier,
      "shell",
      "am",
      "broadcast",
      "-a",
      "android.intent.action.MEDIA_SCANNER_SCAN_FILE",
      "--receiver-include-background",
      "-d",
      Shell.escapeShellArgument("file://\(path)")
    )
  }

  static func directoryExists(device: Device, path: String) throws -> Bool {
    guard device.identifier != nil else {
      throw DeviceError.deviceNotFound
    }
    return (try? adb(device.identifier, "shell", "test", "-d", Shell.escapeShellArgument(path))) != nil
  }

  static func launchLogCat(device: Device) throws {
    guard let serial = device.identifier else {
      throw DeviceError.deviceNotFound
    }
    try Terminal.preferred.launch(command: "\(getAdbPath()) -s \(serial) logcat -v color")
  }

  /// Runs adb against one device. `adb shell` joins its arguments and hands them to the
  /// device shell, so callers quote values that may contain spaces or shell characters.
  @discardableResult
  private static func adb(_ serial: String?, _ arguments: String...) throws -> String {
    guard let serial else {
      throw DeviceError.deviceNotFound
    }
    return try shell.execute(command: getAdbPath(), arguments: ["-s", serial] + arguments)
  }
}
