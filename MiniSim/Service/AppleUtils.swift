import AppKit

enum AppleUtils {
  static var shell: ShellProtocol = Shell()
  static var workspace: NSWorkspace = .shared
  static var fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }

  enum SimulatorApp: Equatable {
    case simulator(path: String)
    case deviceHub(path: String)
  }

  static func clearDerivedData(
    completionQueue: DispatchQueue = .main,
    completion: @escaping (String, Error?) -> Void
  ) {
    DispatchQueue.global(qos: .background).async {
      do {
        let amountCleared = try? shell.execute(command: "du -sh \(DeviceConstants.derivedDataLocation)")
          .match(###"\d+\.?\d+\w+"###).first?.first
        try shell.execute(command: "rm -rf \(DeviceConstants.derivedDataLocation)")
        completionQueue.async {
          completion(amountCleared ?? "", nil)
        }
      } catch {
        completionQueue.async {
          completion("", error)
        }
      }
    }
  }

  // Xcode 27 replaced Developer/Applications/Simulator.app with Device Hub,
  // which lives one level up in Contents/Applications.
  static func simulatorApp(developerDir: String) -> SimulatorApp? {
    let simulator = "\(developerDir)/Applications/Simulator.app"
    if fileExists(simulator) {
      return .simulator(path: simulator)
    }
    let deviceHub = URL(fileURLWithPath: developerDir)
      .deletingLastPathComponent()
      .appendingPathComponent("Applications/DeviceHub.app")
      .path
    return fileExists(deviceHub) ? .deviceHub(path: deviceHub) : nil
  }

  static func launchSimulatorApp(uuid: String) throws {
    guard let developerDir = try? shell.execute(command: DeviceConstants.xcodeSelect, arguments: ["-p"])
      .trimmingCharacters(in: .whitespacesAndNewlines),
      let app = simulatorApp(developerDir: developerDir) else {
      throw DeviceError.xcodeError
    }

    switch app {
    case .simulator(let path):
      // Simulator.app ignores -CurrentDeviceUDID once running, so only launch it once.
      let isSimulatorRunning = workspace.runningApplications
        .contains { $0.bundleIdentifier == "com.apple.iphonesimulator" }
      guard !isSimulatorRunning else {
        return
      }
      try shell.execute(
        command: "\(path)/Contents/MacOS/Simulator",
        arguments: ["--args", "-CurrentDeviceUDID", uuid]
      )

    case .deviceHub(let path):
      // Runs even when Device Hub is already open: the deep link is what shows
      // and raises the requested device. Passing the app path keeps the link on
      // the selected Xcode instead of whichever one owns the devices:// scheme.
      try shell.execute(
        command: DeviceConstants.open,
        arguments: ["-a", path] + (uuid.isEmpty ? [] : ["devices://device/open?id=\(uuid)"])
      )
    }
  }

  static func bootSimulator(uuid: String) throws {
    do {
      try launchSimulatorApp(uuid: uuid)
      try shell.execute(command: DeviceConstants.xcrun, arguments: ["simctl", "boot", uuid])
    } catch {
      if !error.localizedDescription.contains(DeviceConstants.deviceBootedError) {
        throw error
      }
    }
  }

  static func shutdownSimulator(uuid: String) throws {
    do {
      try shell.execute(command: DeviceConstants.xcrun, arguments: ["simctl", "shutdown", uuid])
    } catch {
      if !error.localizedDescription.contains(DeviceConstants.deviceShutdownError) {
        throw error
      }
    }
  }

  static func deleteSimulator(uuid: String) throws {
    try shell.execute(command: DeviceConstants.xcrun, arguments: ["simctl", "delete", uuid])
  }
}
