# MiniSim - Agent Guidelines

MiniSim is a macOS menu bar utility for launching iOS simulators and Android emulators. Written in Swift and AppKit.

## Build Commands

```bash
# Build the project
xcodebuild -scheme MiniSim -configuration Debug build

# Build for release
xcodebuild -scheme MiniSim -configuration Release build

# Clean build
xcodebuild -scheme MiniSim clean build
```

## Testing

```bash
# Run all tests
xcodebuild test -scheme MiniSim -destination 'platform=macOS'

# Run a single test file
xcodebuild test -scheme MiniSim -destination 'platform=macOS' \
  -only-testing:MiniSimTests/DeviceParserTests

# Run a single test method
xcodebuild test -scheme MiniSim -destination 'platform=macOS' \
  -only-testing:MiniSimTests/DeviceParserTests/testIOSSimulatorParser
```

## End-to-end tests

UI tests live in `e2e/` and drive the built app through the accessibility tree with
[e2e](https://e2e.com/docs/desktop) (`@e2e-dev/desktop`, experimental, pinned to an exact version).

```bash
cd e2e
pnpm install
pnpm build:app   # xcodebuild Debug build into ../build
pnpm exec e2e doctor   # checks driver, Accessibility and Screen Recording permissions, app path
pnpm test:e2e    # or: pnpm exec e2e run tests/onboarding.e2e.ts:18
```

- The terminal that runs the tests needs Accessibility and Screen Recording permissions, and the screen must be unlocked.
- Quit any running MiniSim first, the app runs one copy at a time.
- MiniSim only opens a window during onboarding, so the config launches it with `-isOnboardingFinished NO`,
  plus `-showSettings YES` to open Settings. Each suite activates its own window in `beforeEach`.
  The status bar menu is not reachable by the engine yet.
- The app reads and writes the real `com.oskarkwasniewski.MiniSim` defaults, so keep tests from changing preferences.
- Read `pnpm exec e2e guide writing-tests` before adding a test.

## Linting

SwiftLint runs as a build plugin (`SwiftLintPlugins`). Config in `.swiftlint.yml`.
CI runs `swiftlint lint --strict` with the version pinned in `Package.resolved`, so
warnings fail the build.

```bash
# Run SwiftLint
swiftlint lint --strict

# Auto-fix issues
swiftlint --fix
```

## Project Structure

```
MiniSim/
├── Model/           # Data models (Device, Command, Platform, etc.)
├── Service/         # Business logic and services
│   ├── CustomErrors/   # Custom error types
│   └── Terminal/       # Terminal integration
├── Views/           # SwiftUI views
│   ├── Onboarding/     # Onboarding flow
│   ├── CustomCommands/ # Custom commands UI
│   └── ParametersTable/ # Parameters management
├── Extensions/      # Swift extensions
├── MenuItems/       # NSMenu item implementations
├── Components/      # Reusable UI components
└── AppleScript Commands/ # AppleScript integration
```

## Code Style Guidelines

### Imports
- Sort imports alphabetically (enforced by SwiftLint `sorted_imports`)
- Group Foundation/AppKit imports first, then third-party

```swift
import AppKit
import Foundation
import UserNotifications
```

### Naming Conventions
- Types: `PascalCase` (e.g., `DeviceDiscovery`, `ActionExecutor`)
- Variables/functions: `camelCase`
- Enums: `PascalCase` for type, `camelCase` for cases
- Protocols: Suffix with `Protocol` for dependency injection (e.g., `ShellProtocol`, `ADBProtocol`)
- `id` and `ID` are allowed as identifier names

### Types and Protocols
- Use protocols only where tests inject a fake (e.g., `ShellProtocol`, `ADBProtocol`)
- Prefer `struct` for data models, caseless `enum` for stateless helpers with static members
- Use `final class` when inheritance is not needed
- Switch on `Platform` where behavior differs instead of adding per-platform types or factories

```swift
protocol ShellProtocol {
  @discardableResult func execute(command: String, arguments: [String], atPath: String) throws -> String
}

struct Device: Hashable, Encodable {
  var name: String
  var identifier: String?
  var booted = false
}
```

### Error Handling
- Define custom errors as enums conforming to `Error` and `LocalizedError`
- Group related errors in `Service/CustomErrors/`
- Provide meaningful `errorDescription` for user-facing messages

```swift
enum DeviceError: Error, Equatable {
  case deviceNotFound
  case xcodeError
  case unexpected(code: Int)
}

extension DeviceError: LocalizedError {
  public var errorDescription: String? {
    switch self {
    case .deviceNotFound:
      return NSLocalizedString("Selected device was not found...", comment: "")
    }
  }
}
```

### SwiftUI Views
- Use MVVM pattern with nested `ViewModel` class
- ViewModels extend from view type (e.g., `CustomCommands.ViewModel`)
- Use `@Published` for observable state

```swift
extension CustomCommands {
  class ViewModel: ObservableObject {
    @Published var commands: [Command] = []
    @Published var showForm = false
  }
}
```

### Extensions
- File naming: `TypeName+Feature.swift` (e.g., `UserDefaults+Configuration.swift`)
- One extension purpose per file

### Device Submenu Actions
- Declare the item as a `SubMenuAction` in `SubMenuItems` and add it to the right `groups(platform:deviceType:)`
- Handle its tag in `ActionExecutor.perform`, which switches exhaustively over tag and platform

```swift
switch (tag, device.platform) {
case (.copyName, _):
  NSPasteboard.general.copyToPasteboard(text: device.name)
case (.paste, .android):
  try ADB.sendText(device: device, text: text)
case (.paste, .ios):
  throw DeviceError.unsupportedAction
}
```

### Testing
- Test files mirror source structure in `MiniSimTests/`
- Use `@testable import MiniSim`
- Create stub/mock classes for dependencies (see `Mocks/ShellStub.swift`)
- Override class methods in nested test classes for mocking

```swift
class ADBTests: XCTestCase {
  var shellStub: ShellStub!

  override func setUp() {
    shellStub = ShellStub()
    ADB.shell = shellStub
  }
}
```

### SwiftLint Rules (Key Enabled)
- `sorted_imports` - alphabetical import ordering
- `implicit_return` - omit return in single-expression closures
- `trailing_closure` - use trailing closure syntax
- `vertical_whitespace_closing_braces` - no blank lines before closing braces
- `shorthand_optional_binding` - use `if let x` instead of `if let x = x`
- `weak_delegate` - delegates should be weak

### Disabled Rules
- `nesting` - nested types are allowed

### Documentation
- Add JSDoc-style comments for new public functions
- Focus on "why" not "what" for complex logic
- No comments in JSX/SwiftUI describing what renders

### Threading
- Use `Thread.assertBackgroundThread()` for background-only operations
- Main thread assertions available via `Thread+Asserts.swift`

## Dependencies (SPM)
Pin packages to versions (`upToNextMajorVersion`), never branches. Minimum macOS is 13.
- `KeyboardShortcuts` - Global keyboard shortcuts
- `LaunchAtLogin` (LaunchAtLogin-Modern) - Login item management via `SMAppService`
- `Sparkle` - Auto-updates
- `CodeEditor` - Code editing in preferences
- `SymbolPicker` - SF Symbol picker
- `Settings` - Preferences window
- `AcknowList` - Acknowledgements
- `SwiftLintPlugins` - Linting (build plugin, prebuilt binary)

Shell commands go through `Shell` (`Process` running `bash -c`), not a package.
