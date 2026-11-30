import 'package:flutter/material.dart';

/// RNF-06: alto contraste, texto grande, botones ≥ 48 dp.
class SinsaColors {
  static const navy = Color(0xFF001A36);
  static const navyDeep = Color(0xFF000F22);
  static const green = Color(0xFF6FA32C);
  static const grey = Color(0xFF2F3133);
  static const mist = Color(0xFFF5F7FA);
  static const onPrimary = Colors.white;
}

const double kBotonAltoMin = 52;

ButtonStyle botonPrincipalStyle({
  Color background = SinsaColors.navy,
  Color foreground = SinsaColors.onPrimary,
}) {
  return FilledButton.styleFrom(
    backgroundColor: background,
    foregroundColor: foreground,
    disabledBackgroundColor: const Color(0xFF9AA3AD),
    disabledForegroundColor: Colors.white,
    minimumSize: const Size.fromHeight(kBotonAltoMin),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    textStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      height: 1.2,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}

ButtonStyle botonSecundarioStyle() {
  return OutlinedButton.styleFrom(
    foregroundColor: SinsaColors.navy,
    side: const BorderSide(color: SinsaColors.navy, width: 2),
    minimumSize: const Size.fromHeight(kBotonAltoMin),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    textStyle: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      height: 1.2,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}

ThemeData buildCampoServTheme() {
  const textTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      color: SinsaColors.navy,
      height: 1.15,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      color: SinsaColors.navy,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: SinsaColors.navy,
    ),
    titleMedium: TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      color: SinsaColors.navy,
    ),
    bodyLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: SinsaColors.grey,
      height: 1.35,
    ),
    bodyMedium: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      color: SinsaColors.grey,
      height: 1.35,
    ),
    labelLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: SinsaColors.navy,
    ),
  );

  final base = ColorScheme.fromSeed(
    seedColor: SinsaColors.navy,
    primary: SinsaColors.navy,
    onPrimary: SinsaColors.onPrimary,
    secondary: SinsaColors.green,
    onSecondary: Colors.white,
    surface: Colors.white,
    onSurface: SinsaColors.navy,
    brightness: Brightness.light,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: SinsaColors.mist,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: SinsaColors.navy,
      foregroundColor: Colors.white,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
      iconTheme: IconThemeData(color: Colors.white, size: 28),
    ),
    filledButtonTheme: FilledButtonThemeData(style: botonPrincipalStyle()),
    outlinedButtonTheme: OutlinedButtonThemeData(style: botonSecundarioStyle()),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6B7280), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SinsaColors.navy, width: 2.5),
      ),
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: SinsaColors.grey,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      minVerticalPadding: 12,
    ),
  );
}

Color colorEstado(String estado) {
  switch (estado) {
    case 'ASIGNADA':
      return const Color(0xFF1E3A8A);
    case 'EN_SITIO':
      return const Color(0xFFC2410C);
    case 'COMPLETADA':
      return const Color(0xFF047857);
    case 'CANCELADA':
      return const Color(0xFF374151);
    default:
      return SinsaColors.grey;
  }
}

String etiquetaEstado(String estado) {
  switch (estado) {
    case 'ASIGNADA':
      return 'Asignada';
    case 'EN_SITIO':
      return 'En sitio';
    case 'COMPLETADA':
      return 'Completada';
    case 'CANCELADA':
      return 'Cancelada';
    default:
      return estado;
  }
}
