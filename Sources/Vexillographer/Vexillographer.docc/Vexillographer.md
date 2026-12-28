# ``Vexillographer``

How why and where to use Vexillographer, Vexil's SwiftUI-based flag editing UI

## Overview

The second library product of Vexil is Vexillographer, a small SwiftUI tool for displaying and manipulating flags.

![Screenshots](screenshots.png)

## Usage

You include it in your project somewhere and initialise it with a `FlagPole` and the source you want to edit:

```swift
import Vexillographer

struct FlagsView: View {

    let flagPole = FlagPole(hoist: AppFlags.self)

    var body: some View {
        NavigationStack {
            Vexillographer(flagPole: flagPole, editableSource: UserDefaults.standard)
        }
    }

}
```

Vexillographer will then display a searchable list of all of your `Flag`s and `FlagGroup`s, allowing you to drill down your configured flags and edit their values directly.

Vexillographer provides its own list and search field, so place it directly inside a navigation container rather than inside a `Form` or `List`.

If you pass `nil` as the `editableSource`, or leave it out, the flags are displayed read-only.

### Using flag controls in your own views

You can also show individual flags in your own views with ``FlagControl``. Attach the flag pole to a parent view with the `flagPole(_:editableSource:)` modifier, and every `FlagControl` and `Vexillographer` inside it will use that flag pole:

```swift
import Vexillographer

struct SettingsView: View {

    let flagPole = FlagPole(hoist: AppFlags.self)

    var body: some View {
        NavigationStack {
            List {
                FlagControl(flagPole.$developerMenuEnabled) { configuration in
                    FlagToggle(configuration: configuration)
                }
                NavigationLink("All Flags") {
                    Vexillographer()
                }
            }
        }
        .flagPole(flagPole, editableSource: UserDefaults.standard)
    }

}
```

## Where to put Vexillographer

While you can include Vexillographer in your app hidden behind some secret gesture or conditional compilation or feature flag technique (mind that inception), we strongly recommend you don't do this.

Instead, create a separate app and using [App Groups][app-groups] setup [shared user defaults][shared-userdefaults] between it and your app. Add the shared `UserDefaults` to your app's `FlagPole` as one of its sources, and pass the same suite to Vexillographer as its `editableSource`:

```swift
let defaults = UserDefaults(suiteName: "group.com.example.flags")!
let flagPole = FlagPole(
    hoist: AppFlags.self,
    sources: [ FlagValueSourceCoordinator(uncheckedSource: defaults) ]
)
```

Your app will pick up any changes the next time it becomes active.

## Topics

### Beautiful Flag Editing

- ``Vexillographer/Vexillographer``
- ``FlagControl``

[app-groups]: https://developer.apple.com/documentation/bundleresources/entitlements/com_apple_security_application-groups
[shared-userdefaults]: https://medium.com/ios-os-x-development/shared-user-defaults-in-ios-3f15cd2c9409
