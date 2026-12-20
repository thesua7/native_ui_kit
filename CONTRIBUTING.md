# Contributing

Thanks for helping. Keep changes small and focused, with tests.

## Layout and principles

- All UI logic lives in the native cores (`native/ios/NativeUIKit`, `native/android/nativeuikit`).
  The Flutter plugin only maps Pigeon messages to core calls. Never add UI code to the bridge.
- Cancel returns `null` and never throws. Invalid input throws `NativeUIException` with a code.
- Callbacks fire exactly once. Keep no `Activity` or view controller in statics; use weak
  references.
- No network, analytics, persistence or logging of user input. No new Android permissions. No
  reflection or private APIs.
- Public API is explicit (`explicitApi()` in Kotlin, `public` in Swift) and documented. No `!!`,
  no force unwraps, no TODO comments. Keep files small.

## Checks

```sh
# Dart (plugin and test kit)
cd flutter/native_ui_kit && flutter analyze && flutter test
cd flutter/native_ui_kit_test && flutter analyze && flutter test

# Android core
cd native/android && ./gradlew :nativeuikit:ktlintCheck :nativeuikit:detekt :nativeuikit:testDebugUnitTest

# iOS core
swiftlint --strict
cd native/ios/NativeUIKit && xcodebuild test -scheme NativeUIKit -destination 'platform=iOS Simulator,name=iPhone 17'

# Integration tests on a simulator or emulator
cd flutter/native_ui_kit/example && flutter test integration_test
```

After you change `pigeons/native_ui_api.dart`, regenerate the bindings with
`dart run pigeon --input pigeons/native_ui_api.dart`. Do not edit the `*.g.*` files by hand.

## Adding a component

1. Add a request model with `validate()` and a presenter in both cores, with unit tests for
   validation, the result, cancel and rotation or recreation.
2. Add Pigeon messages, regenerate, and map them in both bridges.
3. Add the Dart API, plus a call type and a `when…` stub in `native_ui_kit_test`.
4. Add a demo row and an integration test to the example app.
5. Check accessibility labels, dark mode, large text, RTL and the iPad popover.

## Commits

Use Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
