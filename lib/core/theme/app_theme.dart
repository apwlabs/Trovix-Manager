import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

typedef ThemePrefs = ({ThemeMode mode, bool highContrast});

class ThemeController extends Notifier<ThemePrefs> {
  @override
  ThemePrefs build() => (mode: ThemeMode.system, highContrast: false);

  void cycleMode() => state = (
    mode: ThemeMode.values[(state.mode.index + 1) % 3],
    highContrast: state.highContrast,
  );

  void toggleContrast() => state = (
    highContrast: state.highContrast ? false : true,
    mode: state.mode,
  );
}

final themeProvider = NotifierProvider<ThemeController, ThemePrefs>(
  ThemeController.new,
);

ThemeData buildTheme(Brightness brightness, bool highContrast) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1F6F78),
    brightness: brightness,
    contrastLevel: highContrast ? 1.0 : 0.0,
  ),
  visualDensity: VisualDensity.compact,
);
