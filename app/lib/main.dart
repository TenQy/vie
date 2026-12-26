import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/features/finances/presentation/screens/finances_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: VieApp()));
}

class VieApp extends StatelessWidget {
  const VieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vie',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const FinancesShellScreen(),
    );
  }
}
