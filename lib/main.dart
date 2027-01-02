import 'package:file_manager/core/theme/app_theme.dart';
import 'package:file_manager/features/shell/app_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

// void main() => runApp(const ProviderScope(child: TrovixManagerApp()));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  const options = WindowOptions(
    size: Size(1100, 720),
    minimumSize: Size(480, 360),
    center: true,
    title: 'Files',
    titleBarStyle: TitleBarStyle.hidden,
  );

  windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(const ProviderScope(child: TrovixManagerApp()));
}

class TrovixManagerApp extends ConsumerWidget {
  const TrovixManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Files',
      debugShowCheckedModeBanner: false,
      themeMode: prefs.mode,
      theme: buildTheme(Brightness.light, prefs.highContrast),
      darkTheme: buildTheme(Brightness.dark, prefs.highContrast),
      home: AppShell(),
    );
  }
}
