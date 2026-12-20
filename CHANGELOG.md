# Changelog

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
