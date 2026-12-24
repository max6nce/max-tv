import 'package:material_ui/material_ui.dart';

const coral = Color(0xFFFF806F);
const ink = Color(0xFF101118);

ThemeData maxTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: coral,
    brightness: brightness,
    primary: dark ? coral : const Color(0xFFAD3429),
    onPrimary: dark ? ink : Colors.white,
    surface: dark ? ink : const Color(0xFFF6F6FA),
    surfaceContainer: dark ? const Color(0xFF1C1D27) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xFF161720) : Colors.white,
    onSurface: dark ? const Color(0xFFF6F6FA) : ink,
    onSurfaceVariant: dark ? const Color(0xFFB6B7C7) : const Color(0xFF555766),
    outlineVariant: dark ? const Color(0xFF2C2D3B) : const Color(0xFFE0E1E9),
  );
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    dividerColor: colors.outlineVariant,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLow,
      indicatorColor: colors.primary.withValues(alpha: .16),
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 450)),
  );
}

extension MaxTheme on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
}
