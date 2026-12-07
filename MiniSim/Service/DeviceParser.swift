import Foundation

struct IOSSimulatorParser {
  private struct SimctlOutput: Decodable {
    struct Simulator: Decodable {
      let name: String
      let udid: String
      let state: String
      let deviceTypeIdentifier: String
    }

    let devices: [String: [Simulator]]
  }

  func parse(_ input: String) -> [Device] {
    guard let output = try? JSONDecoder().decode(SimctlOutput.self, from: Data(input.utf8)) else {
      return []
    }
    return output.devices.sorted { $0.key < $1.key }.flatMap { runtimeIdentifier, simulators in
      let osVersion = Self.osVersion(fromRuntime: runtimeIdentifier)
      return simulators.map { simulator in
        Device(
          name: simulator.name,
          version: osVersion,
          identifier: simulator.udid,
          booted: simulator.state == "Booted",
          platform: .ios,
          type: .virtual,
          deviceFamily: DeviceFamily(fromDeviceTypeIdentifier: simulator.deviceTypeIdentifier)
        )
      }
    }
  }

  /// `com.apple.CoreSimulator.SimRuntime.iOS-18-5` -> `iOS 18.5`
  private static func osVersion(fromRuntime identifier: String) -> String {
    let pattern = #"com\.apple\.CoreSimulator\.SimRuntime\.(\w+)-(\d+)-(\d+)"#
    guard let match = identifier.match(pattern).first, match.count >= 4 else {
      return identifier
    }
    return "\(match[1]) \(match[2]).\(match[3])"
  }
}

struct IOSPhysicalDeviceParser {
  private struct DevicectlOutput: Decodable {
    struct Info: Decodable {
      let outcome: String
    }

    struct Entry: Decodable {
      struct DeviceProperties: Decodable {
        let name: String
        let osVersionNumber: String
      }

      struct HardwareProperties: Decodable {
        let udid: String
        /// `simulated` for simulators, which newer Xcode versions list too. Missing on older ones.
        let reality: String?
      }

      struct ConnectionProperties: Decodable {
        let tunnelState: String
      }

      let deviceProperties: DeviceProperties
      let hardwareProperties: HardwareProperties
      let connectionProperties: ConnectionProperties
    }

    struct Result: Decodable {
      let devices: [Entry]
    }

    let info: Info
    let result: Result
  }

  func parse(_ input: String) -> [Device] {
    guard let output = try? JSONDecoder().decode(DevicectlOutput.self, from: Data(input.utf8)),
          output.info.outcome == "success" else {
      return []
    }
    return output.result.devices
      .filter { $0.hardwareProperties.reality != "simulated" }
      .map { entry in
        Device(
          name: entry.deviceProperties.name,
          version: entry.deviceProperties.osVersionNumber,
          identifier: entry.hardwareProperties.udid,
          booted: !["unavailable", "disconnected"].contains(entry.connectionProperties.tunnelState),
          platform: .ios,
          type: .physical
        )
      }
  }
}

struct AndroidEmulatorParser {
  var adb: ADBProtocol.Type = ADB.self

  func parse(_ input: String) -> [Device] {
    let names = input.components(separatedBy: .newlines)
      .filter { !$0.isEmpty && !$0.contains("Storing crashdata") }
    guard !names.isEmpty else {
      return []
    }
    let runningEmulators = (try? adb.runningEmulators()) ?? [:]
    return names.map { name in
      let serial = runningEmulators[name]
      return Device(name: name, identifier: serial, booted: serial != nil, platform: .android, type: .virtual)
    }
  }
}

struct AndroidPhysicalDeviceParser {
  /// Parses `adb devices -l` lines like `R58M123 device usb:1-1 product:x model:SM_A346E device:y`.
  func parse(_ input: String) -> [Device] {
    input.components(separatedBy: .newlines).compactMap { line in
      let fields = line.split(whereSeparator: \.isWhitespace)
      guard let serial = fields.first,
            !serial.hasPrefix("emulator-"),
            let model = fields.first(where: { $0.hasPrefix("model:") }) else {
        return nil
      }
      return Device(
        name: String(model.dropFirst("model:".count)),
        identifier: String(serial),
        booted: true,
        platform: .android,
        type: .physical
      )
    }
  }
}
