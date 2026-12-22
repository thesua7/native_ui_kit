package io.github.thesua7.nativeuikit.flutter

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.github.thesua7.nativeuikit.NativeUI
import io.github.thesua7.nativeuikit.core.Cancellable
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancelChildren
import kotlinx.coroutines.launch
import io.github.thesua7.nativeuikit.ui.WeakActivityProvider

/**
 * Thin Flutter bridge over the native core. One instance per FlutterEngine, so engines never
 * share state. The activity is held weakly and released on detach.
 */
class NativeUiKitPlugin :
    FlutterPlugin,
    ActivityAware,
    NativeUIHostApi {
    private val activities = WeakActivityProvider()
    private var ui: NativeUI? = null
    private var events: NativeUIFlutterApi? = null
    private val requests = mutableMapOf<String, Cancellable>()
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ui = NativeUI(activities)
        events = NativeUIFlutterApi(binding.binaryMessenger)
        NativeUIHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeUIHostApi.setUp(binding.binaryMessenger, null)
        ui?.cancelAll()
        ui = null
        events = null
        requests.clear()
        scope.coroutineContext.cancelChildren()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activities.attach(binding.activity)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activities.attach(binding.activity)
        ui?.onActivityRecreated(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activities.detach()
    }

    override fun onDetachedFromActivity() {
        ui?.cancelAll()
        activities.detach()
    }

    override fun configure(
        theme: ThemeMessage,
        policy: PolicyMessage,
    ) {
        val core = requireUI()
        Mapping.theme(theme)?.let { core.theme = it }
        core.policy = Mapping.policy(policy)
    }

    override fun dismissAll() {
        requireUI().cancelAll()
    }

    override fun cancelRequest(requestId: String) {
        requests.remove(requestId)?.cancel()
    }

    override suspend fun showAlert(
        request: AlertMessage,
        requestId: String?,
    ): Long? =
        awaitModal<Int> (requestId, requests) { done ->
            requireUI().alert(Mapping.alert(request), Mapping.theme(request.theme)) { done(it) }
        }?.toLong()

    override suspend fun showActionSheet(
        request: ActionSheetMessage,
        requestId: String?,
    ): Long? =
        awaitModal<Int> (requestId, requests) { done ->
            requireUI().actionSheet(Mapping.actionSheet(request), Mapping.theme(request.theme)) { done(it) }
        }?.toLong()

    override suspend fun showTextInput(
        request: TextInputMessage,
        requestId: String?,
    ): String? =
        awaitModal (requestId, requests) { done ->
            requireUI().textInput(Mapping.textInput(request), Mapping.theme(request.theme)) { done(it) }
        }

    override suspend fun showContextMenu(
        request: ContextMenuMessage,
        requestId: String?,
    ): Long? =
        awaitModal<Int> (requestId, requests) { done ->
            requireUI().contextMenu(Mapping.contextMenu(request), Mapping.theme(request.theme)) { done(it) }
        }?.toLong()

    override suspend fun showDatePicker(
        request: DatePickerMessage,
        requestId: String?,
    ): DateMessage? =
        awaitModal (requestId, requests) { done ->
            requireUI().datePicker(PickerMapping.datePicker(request), Mapping.theme(request.theme)) { done(it) }
        }?.let(PickerMapping::message)

    override suspend fun showTimePicker(
        request: TimePickerMessage,
        requestId: String?,
    ): TimeMessage? =
        awaitModal (requestId, requests) { done ->
            requireUI().timePicker(PickerMapping.timePicker(request), Mapping.theme(request.theme)) { done(it) }
        }?.let(PickerMapping::message)

    override suspend fun showDateRangePicker(
        request: DateRangePickerMessage,
        requestId: String?,
    ): DateRangeMessage? =
        awaitModal (requestId, requests) { done ->
            requireUI().dateRangePicker(PickerMapping.dateRangePicker(request), Mapping.theme(request.theme)) { done(it) }
        }?.let(PickerMapping::message)

    override suspend fun share(
        request: ShareMessage,
        requestId: String?,
    ): String? =
        awaitModal (requestId, requests) { done -> requireUI().share(FeedbackMapping.share(request), Mapping.theme(request.theme)) { done(it) } }

    override suspend fun showToast(request: ToastMessage): Boolean =
        awaitResult { done -> requireUI().toast(FeedbackMapping.toast(request), Mapping.theme(request.theme)) { done(it) } } ?: false

    override suspend fun showLoading(
        message: String?,
        theme: ThemeMessage?,
        options: LoadingOptionsMessage,
    ) {
        awaitResult<Unit> { done ->
            requireUI().showLoading(
                message,
                Mapping.theme(theme),
                FeedbackMapping.loading(options),
                onEnd = { end -> events?.let { api -> scope.launch { api.onLoadingEnd(FeedbackMapping.loadingEnd(end)) } } },
            ) { done(it) }
        }
    }

    override fun hideLoading() {
        requireUI().hideLoading()
    }

    override fun haptic(type: HapticMessage) {
        requireUI().haptic(FeedbackMapping.haptic(type))
    }

    override suspend fun requestReview(): Boolean = awaitResult { done -> requireUI().requestReview { done(it) } } ?: false

    private fun requireUI(): NativeUI = ui ?: throw FlutterError("no_presenter", "The plugin is detached from its engine.")
}
