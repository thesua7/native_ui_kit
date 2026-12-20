package io.github.thesua7.nativeuikit.flutter

import androidx.fragment.app.FragmentActivity
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.github.thesua7.nativeuikit.NativeUI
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

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ui = NativeUI(activities)
        NativeUIHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeUIHostApi.setUp(binding.binaryMessenger, null)
        ui?.cancelAll()
        ui = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activities.attach(binding.activity)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activities.attach(binding.activity)
        (binding.activity as? FragmentActivity)?.let { ui?.onActivityRecreated(it) }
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

    override suspend fun showAlert(request: AlertMessage): Long? =
        awaitResult<Int> { done ->
            requireUI().alert(Mapping.alert(request), Mapping.theme(request.theme)) { done(it) }
        }?.toLong()

    override suspend fun showActionSheet(request: ActionSheetMessage): Long? =
        awaitResult<Int> { done ->
            requireUI().actionSheet(Mapping.actionSheet(request), Mapping.theme(request.theme)) { done(it) }
        }?.toLong()

    override suspend fun showTextInput(request: TextInputMessage): String? =
        awaitResult { done ->
            requireUI().textInput(Mapping.textInput(request), Mapping.theme(request.theme)) { done(it) }
        }

    override suspend fun showContextMenu(request: ContextMenuMessage): Long? =
        awaitResult<Int> { done ->
            requireUI().contextMenu(Mapping.contextMenu(request), Mapping.theme(request.theme)) { done(it) }
        }?.toLong()

    override suspend fun showDatePicker(request: DatePickerMessage): DateMessage? =
        awaitResult { done ->
            requireUI().datePicker(PickerMapping.datePicker(request), Mapping.theme(request.theme)) { done(it) }
        }?.let(PickerMapping::message)

    override suspend fun showTimePicker(request: TimePickerMessage): TimeMessage? =
        awaitResult { done ->
            requireUI().timePicker(PickerMapping.timePicker(request), Mapping.theme(request.theme)) { done(it) }
        }?.let(PickerMapping::message)

    override suspend fun showDateRangePicker(request: DateRangePickerMessage): DateRangeMessage? =
        awaitResult { done ->
            requireUI().dateRangePicker(PickerMapping.dateRangePicker(request), Mapping.theme(request.theme)) { done(it) }
        }?.let(PickerMapping::message)

    override suspend fun share(request: ShareMessage): String? =
        awaitResult { done -> requireUI().share(FeedbackMapping.share(request), Mapping.theme(request.theme)) { done(it) } }

    override suspend fun showToast(request: ToastMessage): Boolean =
        awaitResult { done -> requireUI().toast(FeedbackMapping.toast(request), Mapping.theme(request.theme)) { done(it) } } ?: false

    override suspend fun showLoading(
        message: String?,
        theme: ThemeMessage?,
    ) {
        awaitResult<Unit> { done -> requireUI().showLoading(message, Mapping.theme(theme)) { done(it) } }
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
