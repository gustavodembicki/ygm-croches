import 'package:material_ui/material_ui.dart';

/// Paleta da logomarca: chocolate, dourado e creme.
abstract final class Cores {
  static const chocolate = Color(0xFF2A150D);
  static const chocolateMedio = Color(0xFF3B1F14);
  static const chocolateClaro = Color(0xFF4E2B1C);
  static const dourado = Color(0xFFD4A15A);
  static const douradoClaro = Color(0xFFF0C987);
  static const creme = Color(0xFFF3E3C3);
  static const cremeSuave = Color(0xFFCDB592);
  static const alerta = Color(0xFFE8836B);
  static const ok = Color(0xFF9CC48A);
}

/// Fontes do sistema Android: serifada nos títulos e cursiva na assinatura da marca.
const fonteSerifada = 'serif';
const estiloAssinatura = TextStyle(fontFamily: 'cursive', fontSize: 20, color: Cores.douradoClaro);

ThemeData temaYgm() {
  final esquema = ColorScheme(
    brightness: Brightness.dark,
    primary: Cores.dourado,
    onPrimary: Cores.chocolate,
    primaryContainer: Cores.chocolateClaro,
    onPrimaryContainer: Cores.douradoClaro,
    secondary: Cores.douradoClaro,
    onSecondary: Cores.chocolate,
    secondaryContainer: Cores.chocolateClaro,
    onSecondaryContainer: Cores.creme,
    surface: Cores.chocolateMedio,
    onSurface: Cores.creme,
    onSurfaceVariant: Cores.cremeSuave,
    surfaceContainerLowest: Cores.chocolate,
    surfaceContainerLow: Cores.chocolateMedio,
    surfaceContainer: Cores.chocolateMedio,
    surfaceContainerHigh: Cores.chocolateClaro,
    surfaceContainerHighest: Cores.chocolateClaro,
    outline: Cores.dourado.withValues(alpha: 0.6),
    outlineVariant: Cores.dourado.withValues(alpha: 0.25),
    error: Cores.alerta,
    onError: Cores.chocolate,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: esquema);
  final t = base.textTheme;
  final texto = t.copyWith(
    displaySmall: t.displaySmall?.copyWith(fontFamily: fonteSerifada, letterSpacing: 4),
    headlineSmall: t.headlineSmall?.copyWith(fontFamily: fonteSerifada, letterSpacing: 1),
    titleLarge: t.titleLarge?.copyWith(fontFamily: fonteSerifada, letterSpacing: 1),
    titleMedium: t.titleMedium?.copyWith(fontFamily: fonteSerifada, fontWeight: FontWeight.w600),
  );
  return base.copyWith(
    scaffoldBackgroundColor: Cores.chocolate,
    textTheme: texto,
    appBarTheme: AppBarTheme(
      backgroundColor: Cores.chocolate,
      foregroundColor: Cores.dourado,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: texto.titleLarge?.copyWith(color: Cores.dourado),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Cores.chocolateMedio, indicatorColor: Cores.chocolateClaro),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: Cores.dourado, foregroundColor: Cores.chocolate),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    dialogTheme: const DialogThemeData(backgroundColor: Cores.chocolateMedio),
  );
}
