import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'native_ui_kit',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/io/github/thesua7/nativeuikit/flutter/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'io.github.thesua7.nativeuikit.flutter',
    ),
    swiftOut: 'ios/native_ui_kit/Sources/native_ui_kit/Messages.g.swift',
  ),
)
enum ActionStyleMessage { normal, cancel, destructive }

enum AppearanceMessage { system, light, dark }

enum PolicyMessage { queue, replace, reject }

class ThemeMessage {
  ThemeMessage({required this.appearance, this.tintArgb});

  int? tintArgb;
  AppearanceMessage appearance;
}

class DialogActionMessage {
  DialogActionMessage({required this.title, required this.style});

  String title;
  ActionStyleMessage style;
}

class AlertMessage {
  AlertMessage({required this.actions, this.title, this.message, this.theme});

  String? title;
  String? message;
  List<DialogActionMessage> actions;
  ThemeMessage? theme;
}

@HostApi()
abstract class NativeUIHostApi {
  void configure(ThemeMessage theme, PolicyMessage policy);

  void dismissAll();

  @async
  int? showAlert(AlertMessage request);
}
