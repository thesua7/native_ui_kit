import 'package:native_ui_kit/src/native_ui_exception.dart';
import 'package:native_ui_kit/src/native_ui_platform.dart';

/// The [NativeUIPlatform] for platforms without native UI (web, desktop).
///
/// Calls that show something throw `NativeUIErrorCode.unsupported`; calls
/// that only close or play something (`dismissAll`, `hideLoading`, `haptic`,
/// `configure`) do nothing, so shared code needs no platform checks for them.
/// It forwards through [noSuchMethod], so new methods are covered too.
class UnsupportedNativeUI implements NativeUIPlatform {
  /// Creates it.
  const new();

  static const _noOps = {#configure, #dismissAll, #hideLoading, #haptic};

  @override
  Object? noSuchMethod(Invocation invocation) {
    if (_noOps.contains(invocation.memberName)) return Future<void>.value();
    return Future<Never>.error(
      const NativeUIException(
        NativeUIErrorCode.unsupported,
        'Native UI is only available on iOS and Android.',
      ),
    );
  }
}
