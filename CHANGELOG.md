# Changelog

## 0.2.0

Production-hardening release. Behaviour changes are marked **(changed)**.

* **Never hangs:** a modal whose UI disappears without a callback (activity finished, plain
  `Activity` destroyed, view controller released, popup of a destroyed activity) now completes
  with `null` and frees the queue.
* **Per-request cancel:** every modal call takes a `NativeUICancelToken` (Dart) or returns a
  `Cancellable` (Swift/Kotlin); Swift `async` variants honour task cancellation.
* **Text input:** lengths count what users see (an emoji or a Bengali conjunct is one), IME
  composition is never cut, paste is filtered for number/decimal keyboards, and results come back
  with ASCII digits and `.` as the decimal separator. New `label` and `contentType` (AutoFill /
  autofill, password managers, autocorrect and capitalisation). A character counter appears near
  the limit. **(changed)** Errors show after a 800 ms pause or a submit attempt, then live; on
  Android OK stays enabled and an invalid submit keeps the dialog open. Regex `pattern` must match
  the whole text on both platforms.
* **Toast:** **(changed)** 4 s, or 10 s when long or with an action; with a screen reader on, a
  toast with an action waits for the user. New `position`, `offset` and `queue`. Android Snackbar
  stays clear of system bars, the cutout and the keyboard; success and error use accessible colour
  pairs and icons in light and dark.
* **Loading HUD:** 300 ms grace time, 500 ms minimum, in-place message update, **(changed)** a
  30 s default `timeout`, optional `cancellable`, `onEnd` callback, Reduce Motion fade, and it
  steps aside while a modal is shown.
* **Pickers:** the iOS sheet asks before discarding a changed selection, scales with Dynamic
  Type, keeps the 12/24-hour choice with other locale keywords and is DST-safe.
* **Share:** URLs must be absolute; Android waits 500 ms on resume for the chosen target.
* **Localization:** default strings in English, Bengali, Arabic, Spanish, French, German, Hindi,
  Japanese and Chinese (Simplified).
* **Platforms:** on web and desktop, modal calls throw `NativeUIErrorCode.unsupported` and
  `dismissAll`, `hideLoading` and `haptic` do nothing (`NativeUI.isSupportedPlatform`).
* **Packaging:** the CocoaPods plugin compiles the core in (no separate pod needed); fixed
  CocoaPods resource bundle lookup so localized strings load; Android core has a Maven publication.

## 0.1.0

* First release.
* Native alert, action sheet, text input, context menu, date, time and date range pickers, share,
  toast, loading HUD, haptics and in-app review on iOS 15+ and Android API 24+.
* Text input validation: `required`, `minLength` and `pattern` with error texts, checked natively
  on every change. The confirm button is disabled while the text is invalid.
* Theming that inherits the host by default, with `configure()` and per-call overrides.
* Queue, replace and reject presentation policies, and `dismissAll()`.
* Lifecycle hardening: callbacks survive rotation and recreation and complete as cancelled on
  engine detach.
