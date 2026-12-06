import AppKit

extension Device {
  /// Focuses the device window when booted, boots the device otherwise. Runs off the main
  /// thread because launching an emulator blocks until the emulator quits.
  func launchOrFocus() {
    DispatchQueue.global(qos: .userInitiated).async {
      if booted {
        focus()
        return
      }
      do {
        try launch()
      } catch {
        NSAlert.showError(message: error.localizedDescription)
      }
    }
  }

  func launch(additionalArgs: [String] = []) throws {
    Thread.assertBackgroundThread()
    switch platform {
    case .ios:
      try AppleUtils.bootSimulator(uuid: identifier ?? "")
    case .android:
      try ADB.launchEmulator(name: name, additionalArgs: additionalArgs)
    }
  }

  func delete() throws {
    Thread.assertBackgroundThread()
    switch platform {
    case .ios:
      if let identifier {
        try AppleUtils.deleteSimulator(uuid: identifier)
      }
    case .android:
      try ADB.deleteEmulator(self)
    }
  }

  func shutdown() throws {
    Thread.assertBackgroundThread()
    guard let identifier, !identifier.isEmpty else {
      throw DeviceError.deviceNotFound
    }
    switch platform {
    case .ios:
      try AppleUtils.shutdownSimulator(uuid: identifier)
    case .android:
      try ADB.shutdownEmulator(serial: identifier)
    }
  }

  func focus() {
    Thread.assertBackgroundThread()
    let runningApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }

    if platform == .ios, let identifier {
      try? AppleUtils.launchSimulatorApp(uuid: identifier)
    }

    for app in runningApps {
      guard let bundleURL = app.bundleURL?.absoluteString else {
        continue
      }
      let isEmulator = bundleURL.contains("qemu-system")
      guard isEmulator || bundleURL.contains("Simulator.app") else {
        continue
      }

      for window in AccessibilityElement.allWindowsForPID(app.processIdentifier) {
        guard let title = window.attribute(key: .title, type: String.self), matchesWindow(title: title) else {
          continue
        }
        if isEmulator {
          AccessibilityElement.forceFocus(pid: app.processIdentifier)
        } else {
          window.performAction(key: kAXRaiseAction)
          app.activate(options: [.activateIgnoringOtherApps])
        }
      }
    }
  }

  private func matchesWindow(title: String) -> Bool {
    switch platform {
    case .android:
      // Emulator windows are titled "Android Emulator - <avd name>:<port>".
      return title.match(#"(?<=- ).*?(?=:)"#).first?.first == name
    case .ios:
      // Simulator windows are titled "<device name> <U+2013> <runtime>".
      let deviceName = title.components(separatedBy: "\u{2013}").first ?? ""
      return deviceName.trimmingCharacters(in: .whitespacesAndNewlines) == name
    }
  }
}
