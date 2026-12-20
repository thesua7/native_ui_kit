import Flutter
import NativeUIKit
import UIKit

/// Thin Flutter bridge over the native core. One instance per FlutterEngine, so engines never
/// share state. Flutter calls plugins on the main thread.
@MainActor
public final class NativeUiKitPlugin: NSObject, @preconcurrency FlutterPlugin, @preconcurrency NativeUIHostApi {
    private let ui: NativeUI

    private init(registrar: FlutterPluginRegistrar) {
        ui = NativeUI(context: RegistrarPresentationContext(registrar: registrar))
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let plugin = NativeUiKitPlugin(registrar: registrar)
        NativeUIHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: plugin)
        registrar.publish(plugin)
    }

    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        NativeUIHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
        ui.cancelAll()
    }

    func configure(theme: ThemeMessage, policy: PolicyMessage) throws {
        if let theme = Mapping.theme(theme) { ui.theme = theme }
        ui.policy = Mapping.policy(policy)
    }

    func dismissAll() throws {
        ui.cancelAll()
    }

    func showAlert(request: AlertMessage) async throws -> Int64? {
        try await run { try await $0.alert(Mapping.alert(request), theme: Mapping.theme(request.theme)) }
            .map(Int64.init)
    }

    func showActionSheet(request: ActionSheetMessage) async throws -> Int64? {
        try await run { try await $0.actionSheet(Mapping.actionSheet(request), theme: Mapping.theme(request.theme)) }
            .map(Int64.init)
    }

    func showTextInput(request: TextInputMessage) async throws -> String? {
        try await run { try await $0.textInput(Mapping.textInput(request), theme: Mapping.theme(request.theme)) }
    }

    func showContextMenu(request: ContextMenuMessage) async throws -> Int64? {
        try await run { try await $0.contextMenu(Mapping.contextMenu(request), theme: Mapping.theme(request.theme)) }
            .map(Int64.init)
    }

    func showDatePicker(request: DatePickerMessage) async throws -> DateMessage? {
        try await run { try await $0.datePicker(PickerMapping.datePicker(request), theme: Mapping.theme(request.theme)) }
            .map(PickerMapping.message)
    }

    func showTimePicker(request: TimePickerMessage) async throws -> TimeMessage? {
        try await run { try await $0.timePicker(PickerMapping.timePicker(request), theme: Mapping.theme(request.theme)) }
            .map(PickerMapping.message)
    }

    func showDateRangePicker(request: DateRangePickerMessage) async throws -> DateRangeMessage? {
        let mapped = PickerMapping.dateRangePicker(request)
        return try await run { try await $0.dateRangePicker(mapped, theme: Mapping.theme(request.theme)) }
            .map(PickerMapping.message)
    }

    func share(request: ShareMessage) async throws -> String? {
        try await run { try await $0.share(FeedbackMapping.share(request), theme: Mapping.theme(request.theme)) }
    }

    func showToast(request: ToastMessage) async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            ui.toast(FeedbackMapping.toast(request), theme: Mapping.theme(request.theme)) { result in
                continuation.resume(with: result.mapError { Mapping.flutterError($0) })
            }
        }
    }

    func showLoading(message: String?, theme: ThemeMessage?) async throws {
        try await run { try $0.showLoading(message: message, theme: Mapping.theme(theme)) }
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
