## 0.2.0

* Parity with `native_ui_kit` 0.2.0: cancel tokens (a cancelled token records nothing), text input
  `label`/`contentType`, toast `position`/`offset`/`queue`, loading `timeout`/`cancellable`/`onEnd`.
* `endLoading(reason)` simulates a HUD timeout or user cancel.

## 0.1.0

* First release: `FakeNativeUI` with call recording, `when…` stubs, `whenAnyCancel`,
  `whenError`, `verifyShown` and `verifyNotShown`.
* `TextInputCall` records validation rules; the fake rejects invalid rules like the platform.
