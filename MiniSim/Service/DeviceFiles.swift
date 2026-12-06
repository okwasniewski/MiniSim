import AppKit

enum AndroidFiles {
  /// Device manufacturers name the internal storage downloads folder differently.
  static let downloadsPaths = ["/sdcard/Download", "/sdcard/Downloads"]

  static func destinationPath(for file: UploadFileReference, in directory: String) -> String {
    ([directory] + file.destinationComponents).joined(separator: "/")
  }

  static func upload(to device: Device) throws {
    let downloadsPath = try downloadsPaths.first { try ADB.directoryExists(device: device, path: $0) }
    guard let downloadsPath else {
      throw DeviceFilesError.downloadsFolderNotFound
    }

    let result = try UploadHelpers.processUploadItems(
      selectedUrls: UploadHelpers.pickUploadItems(destinationLabel: "Downloads"),
      destinationLabel: "Downloads"
    ) { file in
      try ADB.push(
        device: device,
        sourcePath: file.sourceURL.path,
        destinationPath: destinationPath(for: file, in: downloadsPath)
      )
    }
    guard let summary = result.summary else {
      return
    }

    // Pushed files only show up in the Files and Photos apps on Android 11+ after a media scan.
    // See https://stackoverflow.com/questions/66929450 and https://stackoverflow.com/questions/64552886
    _ = try? ADB.broadcastMediaScan(device: device, path: downloadsPath)
    MiniSim.showSuccessMessage(title: "Upload complete", message: "Uploaded \(summary) to \(downloadsPath).")
  }
}

enum SimulatorFiles {
  static func upload(to device: Device) throws {
    let storageURL = try fileProviderStorageURL(for: device)
    let fileManager = FileManager.default

    let result = try UploadHelpers.processUploadItems(
      selectedUrls: UploadHelpers.pickUploadItems(destinationLabel: "Local Files"),
      destinationLabel: "Local Files",
      directoryStartHandler: { directoryURL in
        // Creates selected folders up front so empty ones are uploaded too.
        try fileManager.createDirectory(
          at: storageURL.appendingPathComponent(directoryURL.lastPathComponent, isDirectory: true),
          withIntermediateDirectories: true
        )
      },
      fileHandler: { file in
        let destination = file.destinationComponents.reduce(storageURL) { $0.appendingPathComponent($1) }
        try fileManager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: destination.path) {
          try fileManager.removeItem(at: destination)
        }
        try fileManager.copyItem(at: file.sourceURL, to: destination)
      }
    )
    guard let summary = result.summary else {
      return
    }
    MiniSim.showSuccessMessage(title: "Upload complete", message: "Uploaded \(summary) to Local Files.")
  }

  static func open(_ device: Device) throws {
    let storageURL = try fileProviderStorageURL(for: device)
    Thread.runOnMain {
      if !NSWorkspace.shared.open(storageURL) {
        NSWorkspace.shared.activateFileViewerSelecting([storageURL])
      }
    }
  }

  /// Folder backing "On My iPhone" in the simulator's Files app.
  static func fileProviderStorageURL(for device: Device) throws -> URL {
    guard let identifier = device.identifier, !identifier.isEmpty else {
      throw DeviceFilesError.simulatorDataNotFound
    }

    let appGroupsURL = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent("Library/Developer/CoreSimulator/Devices", isDirectory: true)
      .appendingPathComponent(identifier, isDirectory: true)
      .appendingPathComponent("data/Containers/Shared/AppGroup", isDirectory: true)
    guard FileManager.default.fileExists(atPath: appGroupsURL.path) else {
      throw DeviceFilesError.simulatorDataNotFound
    }

    let candidates = try FileManager.default
      .contentsOfDirectory(at: appGroupsURL, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
      .compactMap { groupURL -> (url: URL, identifier: String)? in
        let storageURL = groupURL.appendingPathComponent("File Provider Storage", isDirectory: true)
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
          return nil
        }
        return (storageURL, containerIdentifier(of: groupURL) ?? "")
      }

    let storage = candidates.first { $0.identifier == "group.com.apple.FileProvider.LocalStorage" }
      ?? candidates.first { $0.identifier.contains("FileProvider") }
      ?? candidates.first
    guard let storage else {
      throw DeviceFilesError.fileProviderStorageNotFound
    }
    return storage.url
  }

  private static func containerIdentifier(of groupURL: URL) -> String? {
    let metadataURL = groupURL.appendingPathComponent(".com.apple.mobile_container_manager.metadata.plist")
    guard let data = try? Data(contentsOf: metadataURL),
          let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
      return nil
    }
    return plist["MCMMetadataIdentifier"] as? String
  }
}

enum DeviceFilesError: LocalizedError {
  case downloadsFolderNotFound
  case simulatorDataNotFound
  case fileProviderStorageNotFound

  var errorDescription: String? {
    switch self {
    case .downloadsFolderNotFound:
      return NSLocalizedString(
        "Downloads folder not found on device. Expected /sdcard/Download or /sdcard/Downloads.",
        comment: ""
      )
    case .simulatorDataNotFound:
      return NSLocalizedString("Simulator data folder not found. Boot the simulator and try again.", comment: "")
    case .fileProviderStorageNotFound:
      return NSLocalizedString(
        "File Provider Storage folder not found. Boot the simulator and open the Files app once, then try again.",
        comment: ""
      )
    }
  }
}
