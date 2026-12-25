import 'package:flutter/widgets.dart';

import '../core/app_state.dart';

/// Makes the prototype state available to every screen, including routes pushed on top of the app.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
