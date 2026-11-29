import 'package:flutter/material.dart';

class SinsaColors {
  static const navy = Color(0xFF002D5A);
  static const navyDeep = Color(0xFF001A36);
  static const green = Color(0xFF8CC63F);
  static const grey = Color(0xFF58595B);
  static const mist = Color(0xFFEEF3F8);
}

ThemeData buildCampoServTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: SinsaColors.navy,
    primary: SinsaColors.navy,
    secondary: SinsaColors.green,
    surface: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: SinsaColors.mist,
    appBarTheme: const AppBarTheme(
      backgroundColor: SinsaColors.navy,
      foregroundColor: Colors.white,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SinsaColors.navy,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.white,
    ),
  );
}

Color colorEstado(String estado) {
  switch (estado) {
    case 'ASIGNADA':
      return const Color(0xFF1D4ED8);
    case 'EN_SITIO':
      return const Color(0xFFEA580C);
    case 'COMPLETADA':
      return const Color(0xFF059669);
    case 'CANCELADA':
      return const Color(0xFF64748B);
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
