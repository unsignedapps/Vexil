# Flag Publishing

Vexil supports real-time updates when flag values change through Combine publishers and `AsyncSequence`s.

## Overview

A key part of declarative programming is the ability to react to changes over time. Any time a ``FlagValueSource`` is added or removed, or one of those sources reports a change, the ``FlagPole`` lets its subscribers know.

### Subscribing to individual flags

A common approach is to subscribe to an individual flag and update your app when that flag changes. Prefix the flag with a `$` to access its ``FlagWigwag``, which is both a `Publisher` and an `AsyncSequence`:

```swift
let flagPole = FlagPole(hoist: MyFlags.self)

flagPole.subgroup.$myBooleanFlag
    .sink { value in
        // .. do something with the value
    }

for await value in flagPole.subgroup.$myBooleanFlag {
    // .. do something with the value
}
```

The current value is emitted immediately, and then again every time the flag may have changed. That can include values you've already seen, so if you only want to know when the value is different, remove the duplicates:

```swift
flagPole.subgroup.$myBooleanFlag
    .removeDuplicates()
    .sink { value in
        // .. do something when the flag value is different
    }
```

You can do the same with the `AsyncSequence` by importing [AsyncAlgorithms](https://github.com/apple/swift-async-algorithms).

### Subscribing to the whole flag pole

There are three ways to subscribe to every flag, depending on what you need:

| Publisher | AsyncSequence | Emits |
|-----------|---------------|-------|
| ``FlagPole/flagPublisher`` | ``FlagPole/flags`` | Your root ``FlagContainer``. Values are looked up when you access them. |
| ``FlagPole/snapshotPublisher`` | ``FlagPole/snapshots`` | A ``Snapshot`` of the values, which will not change after it was emitted. |
| ``FlagPole/changePublisher`` | ``FlagPole/changes`` | A ``FlagChange`` describing which flags have changed. |

```swift
flagPole.flagPublisher
    .sink { flags in
        // ... do something with the flags
    }
```

Prefer ``FlagPole/flagPublisher`` unless you need the values to be stable, as taking a snapshot needs to look up every changed flag.

These emit whenever flags *may* have changed. `UserDefaults`, for example, can't tell us which of its keys were changed.

### Changes from other apps

If you share a `UserDefaults` suite between apps, changes made by another app are picked up the next time your app becomes active. This is not supported on watchOS.
