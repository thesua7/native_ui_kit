import Flutter
#if canImport(NativeUIKit)
import NativeUIKit // Swift Package Manager; CocoaPods compiles the core into this module.
#endif
import UIKit

/// Thin Flutter bridge over the native core. One instance per FlutterEngine, so engines never
/// share state. Flutter calls plugins on the main thread.
@MainActor
public final class NativeUiKitPlugin: NSObject, @preconcurrency FlutterPlugin, @preconcurrency NativeUIHostApi {
    private let ui: NativeUI
    private let events: NativeUIFlutterApi
    private var requests: [String: Cancellable] = [:]

    private init(registrar: FlutterPluginRegistrar) {
        ui = NativeUI(context: RegistrarPresentationContext(registrar: registrar))
        events = NativeUIFlutterApi(binaryMessenger: registrar.messenger())
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let plugin = NativeUiKitPlugin(registrar: registrar)
        NativeUIHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: plugin)
        registrar.publish(plugin)
    }

    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        NativeUIHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
        ui.cancelAll()
        requests.removeAll()
    }

    func configure(theme: ThemeMessage, policy: PolicyMessage) throws {
        if let theme = Mapping.theme(theme) { ui.theme = theme }
        ui.policy = Mapping.policy(policy)
    }

    func dismissAll() throws {
        ui.cancelAll()
    }

    func cancelRequest(requestId: String) throws {
        requests.removeValue(forKey: requestId)?.cancel()
    }

    func showAlert(request: AlertMessage, requestId: String?) async throws -> Int64? {
        try await modal(requestId) { ui.alert(Mapping.alert(request), theme: Mapping.theme(request.theme), completion: $0) }
            .map(Int64.init)
    }

    func showActionSheet(request: ActionSheetMessage, requestId: String?) async throws -> Int64? {
        try await modal(requestId) {
            ui.actionSheet(Mapping.actionSheet(request), theme: Mapping.theme(request.theme), completion: $0)
        }.map(Int64.init)
    }

    func showTextInput(request: TextInputMessage, requestId: String?) async throws -> String? {
        try await modal(requestId) {
            ui.textInput(Mapping.textInput(request), theme: Mapping.theme(request.theme), completion: $0)
        }
    }

    func showContextMenu(request: ContextMenuMessage, requestId: String?) async throws -> Int64? {
        try await modal(requestId) {
            ui.contextMenu(Mapping.contextMenu(request), theme: Mapping.theme(request.theme), completion: $0)
        }.map(Int64.init)
    }

    func showDatePicker(request: DatePickerMessage, requestId: String?) async throws -> DateMessage? {
        try await modal(requestId) {
            ui.datePicker(PickerMapping.datePicker(request), theme: Mapping.theme(request.theme), completion: $0)
        }.map(PickerMapping.message)
    }

    func showTimePicker(request: TimePickerMessage, requestId: String?) async throws -> TimeMessage? {
        try await modal(requestId) {
            ui.timePicker(PickerMapping.timePicker(request), theme: Mapping.theme(request.theme), completion: $0)
        }.map(PickerMapping.message)
    }

    func showDateRangePicker(request: DateRangePickerMessage, requestId: String?) async throws -> DateRangeMessage? {
        let mapped = PickerMapping.dateRangePicker(request)
        return try await modal(requestId) { ui.dateRangePicker(mapped, theme: Mapping.theme(request.theme), completion: $0) }
            .map(PickerMapping.message)
    }

    func share(request: ShareMessage, requestId: String?) async throws -> String? {
        try await modal(requestId) {
            ui.share(FeedbackMapping.share(request), theme: Mapping.theme(request.theme), completion: $0)
        }
    }

    func showToast(request: ToastMessage) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            ui.toast(FeedbackMapping.toast(request), theme: Mapping.theme(request.theme)) { result in
                continuation.resume(with: result.mapError { Mapping.flutterError($0) })
            }
        }
    }

    func showLoading(message: String?, theme: ThemeMessage?, options: LoadingOptionsMessage) async throws {
        let events = self.events
        let onEnd: (LoadingEnd) -> Void = { end in
            // Fire and forget: nothing to do if the Dart side is gone.
            Task { @MainActor in try? await events.onLoadingEnd(reason: FeedbackMapping.loadingEnd(end)) }
        }
        try await run {
            try $0.showLoading(
                message: message, theme: Mapping.theme(theme), options: FeedbackMapping.loading(options), onEnd: onEnd
            )
        }
    }

    func hideLoading() throws {
        ui.hideLoading()
    }

    func haptic(type: HapticMessage) throws {
        ui.haptic(FeedbackMapping.haptic(type))
    }

    func requestReview() async throws -> Bool {
        try await run { try $0.requestReview() }
    }

    /// Runs a modal and registers it under `requestId`, so Dart can close it alone.
    private func modal<Value>(
        _ requestId: String?,
        _ start: (@escaping (Result<Value?, NativeUIError>) -> Void) -> Cancellable
    ) async throws -> Value? {
        try await withCheckedThrowingContinuation { continuation in
            var completed = false
            let handle = start { [weak self] result in
                completed = true
                if let requestId { self?.requests[requestId] = nil }
                continuation.resume(with: result.mapError { Mapping.flutterError($0) })
            }
            if let requestId, !completed { requests[requestId] = handle }
        }
    }

    private func run<Value>(_ body: (NativeUI) async throws -> Value) async throws -> Value {
        do {
            return try await body(ui)
        } catch {
            throw Mapping.flutterError(error)
        }
    }
}

/// Presents in the window of this engine's Flutter view, so multiple engines stay isolated.
@MainActor
final class RegistrarPresentationContext: PresentationContext {
    private weak var registrar: FlutterPluginRegistrar?
    private let fallback = ActiveScenePresentationContext()

    init(registrar: FlutterPluginRegistrar) {
        self.registrar = registrar
    }

    var window: UIWindow? { registrar?.viewController?.view.window ?? fallback.window }
}
