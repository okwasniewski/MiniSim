import AppKit

class AppleUtils {
  static var shell: ShellProtocol = Shell()
  static var workspace: NSWorkspace = .shared
  static var fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }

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

  enum SimulatorApp: Equatable {
    case simulator(path: String)
    case deviceHub(path: String)
  }

  // Xcode 27 replaced Developer/Applications/Simulator.app with Device Hub,
  // which lives one level up in Contents/Applications.
  static func simulatorApp(developerDir: String) -> SimulatorApp? {
    let simulator = "\(developerDir)/Applications/\(DeviceConstants.BundleURL.simulator.rawValue)"
    if fileExists(simulator) {
      return .simulator(path: simulator)
    }

    let deviceHub = URL(fileURLWithPath: developerDir)
      .deletingLastPathComponent()
      .appendingPathComponent("Applications")
      .appendingPathComponent(DeviceConstants.BundleURL.deviceHub.rawValue)
      .path
    if fileExists(deviceHub) {
      return .deviceHub(path: deviceHub)
    }

    return nil
  }

  static func launchSimulatorApp(uuid: String) throws {
    guard let activeDeveloperDir = try? shell.execute(
      command: DeviceConstants.ProcessPaths.xcodeSelect.rawValue,
      arguments: ["-p"]
    )
      .trimmingCharacters(in: .whitespacesAndNewlines),
      let app = simulatorApp(developerDir: activeDeveloperDir) else {
      throw DeviceError.xcodeError
    }

    switch app {
    case .simulator(let path):
      // Simulator.app ignores -CurrentDeviceUDID once running, so only launch it once.
      let isSimulatorRunning = workspace.runningApplications
        .contains { $0.bundleIdentifier == "com.apple.iphonesimulator" }
      guard !isSimulatorRunning else { return }

      try shell.execute(
        command: "\(path)/Contents/MacOS/Simulator",
        arguments: ["--args", "-CurrentDeviceUDID", uuid]
      )

    case .deviceHub(let path):
      // Runs even when Device Hub is already open: the deep link is what shows
      // and raises the requested device. Passing the app path keeps the link on
      // the selected Xcode instead of whichever one owns the devices:// scheme.
      try shell.execute(
        command: DeviceConstants.ProcessPaths.open.rawValue,
        arguments: ["-a", path] + (uuid.isEmpty ? [] : ["devices://device/open?id=\(uuid)"])
      )
    }
  }
}
