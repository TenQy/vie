import 'package:material_ui/material_ui.dart';

/// Propagates global monetary privacy masking to every [MoneyText] in the tree.
class PrivacyModeScope extends InheritedWidget {
  final bool masked;

  const PrivacyModeScope({
    super.key,
    required this.masked,
    required super.child,
  });

  static bool isMasked(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<PrivacyModeScope>();
    return scope?.masked ?? false;
  }

  @override
  bool updateShouldNotify(PrivacyModeScope oldWidget) =>
      oldWidget.masked != masked;
}
