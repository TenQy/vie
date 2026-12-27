import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/privacy_mode_scope.dart';
import 'package:vie/core/widgets/vie_splash_gate.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/screens/finances_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: VieApp()));
}

class VieApp extends ConsumerWidget {
  const VieApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final masked = ref.watch(privacyModeProvider);
    return MaterialApp(
      title: 'Vie',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (context, child) => PrivacyModeScope(
        masked: masked,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const VieSplashGate(child: FinancesShellScreen()),
    );
  }
}
