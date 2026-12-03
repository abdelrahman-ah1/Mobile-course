import 'package:material_ui/material_ui.dart';

import 'models/task.dart';

abstract final class AppTheme {
  static const _seedColor = Color(0xFF4F46E5);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return ThemeData(
      colorScheme: colorScheme,
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: rounded,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Accent color for a task priority, tuned for light or dark backgrounds.
  static Color priorityColor(TaskPriority priority, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (priority) {
      TaskPriority.low =>
        isDark ? Colors.green.shade300 : Colors.green.shade700,
      TaskPriority.medium =>
        isDark ? Colors.orange.shade300 : Colors.orange.shade800,
      TaskPriority.high => isDark ? Colors.red.shade300 : Colors.red.shade700,
    };
  }
}
