import Foundation

protocol DeviceDiscoveryService {
  func getDevices(type: DeviceType) throws -> [Device]
}

enum DeviceDiscovery {
  static func service(for platform: Platform) -> DeviceDiscoveryService {
    switch platform {
    case .ios:
      return IOSDeviceDiscovery()
    case .android:
      return AndroidDeviceDiscovery()
    }
  }

  /// Lists devices of `platforms`, running every listing tool in parallel. Results keep the
  /// order of `platforms` and `types`; the first failure is rethrown.
  static func devices(
    platforms: [Platform],
    types: [DeviceType] = [.virtual, .physical]
  ) throws -> [Device] {
    let jobs = platforms.flatMap { platform in types.map { (platform, $0) } }
    var results = [Result<[Device], Error>](repeating: .success([]), count: jobs.count)
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: jobs.count) { index in
      let (platform, type) = jobs[index]
      let result = Result { try service(for: platform).getDevices(type: type) }
      lock.lock()
      results[index] = result
      lock.unlock()
    }
    return try results.flatMap { try $0.get() }
  }
}

final class AndroidDeviceDiscovery: DeviceDiscoveryService {
  var shell: ShellProtocol = Shell()

  func getDevices(type: DeviceType) throws -> [Device] {
    switch type {
    case .physical:
      let output = try shell.execute(command: ADB.getAdbPath(), arguments: ["devices", "-l"])
      return AndroidPhysicalDeviceParser().parse(output)
    case .virtual:
      let output = try shell.execute(command: ADB.getEmulatorPath(), arguments: ["-list-avds"])
      return AndroidEmulatorParser().parse(output)
    }
  }
}

final class IOSDeviceDiscovery: DeviceDiscoveryService {
  var shell: ShellProtocol = Shell()

  func getDevices(type: DeviceType) throws -> [Device] {
    switch type {
    case .physical:
      return getPhysicalDevices()
    case .virtual:
      let output = try shell.execute(
        command: DeviceConstants.xcrun,
        arguments: ["simctl", "list", "devices", "available", "-j"]
      )
      return IOSSimulatorParser().parse(output)
    }
  }

  /// Best effort: `devicectl` needs Xcode 15 and only writes JSON to a file.
  private func getPhysicalDevices() -> [Device] {
    let outputFile = FileManager.default.temporaryDirectory
      .appendingPathComponent("devicectl-\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: outputFile) }

    guard (try? shell.execute(
      command: DeviceConstants.xcrun,
      arguments: ["devicectl", "list", "devices", "-j", outputFile.path]
    )) != nil,
      let output = try? String(contentsOf: outputFile, encoding: .utf8) else {
      return []
    }
    return IOSPhysicalDeviceParser().parse(output)
  }
}
