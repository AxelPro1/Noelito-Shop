// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

abstract final class AppTokens {
  // Paleta Flagship Streetwear (60% Void Carbon / 30% Graphite / 10% Hyper-Volt)
  static const Color obsidianCanvas = Color(0xFF08090C);
  static const Color cardSurface = Color(0xFF12141C);
  static const Color elevatedSurface = Color(0xFF1A1D28);
  static const Color showcaseSurface = Color(0xFF11131B);
  static const Color creamSurface = Color(0xFFF4F3EE);
  static const Color creamCardInner = Color(0xFF181A24);

  // Acentos de Alto Impacto
  static const Color voltAccent = Color(
    0xFFD4FF00,
  ); // Eléctrico principal (usar con textDark)
  static const Color oliveAccent = Color(
    0xFFE63E11,
  ); // Solar Flame (alto contraste con blanco)
  static const Color primaryCrimson = Color(
    0xFFFF2E4C,
  ); // Alertas y badges vivos
  static const Color alibabaAccent = Color(0xFFFF6B00); // Mayorista / Drops
  static const Color savingsEmerald = Color(
    0xFF2EE59D,
  ); // Confirmaciones / Stock activo
  static const Color warningGold = Color(0xFFFFC83D); // Rating / Destacados

  // Texto y Bordes Especulares
  static const Color textPrimary = Color(0xFFF7F8FA);
  static const Color textDark = Color(0xFF090A0E);
  static const Color textMuted = Color(0xFF8C92A4);
  static const Color borderSubtle = Color(0x1FFFFFFF);
  static const Color borderBright = Color(0x3DFFFFFF);

  // Compatibilidad con módulos existentes
  static const Color glassDarkTint = cardSurface;
  static const Color glassWhiteTint = Color(0x16FFFFFF);
  static const Curve gsapPower3Out = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve gsapBackOut = Curves.easeOutBack;

  // Escala espacial 8pt
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;

  // Radios concéntricos
  static const BorderRadius radiusCard = BorderRadius.all(Radius.circular(24));
  static const BorderRadius radiusInner = BorderRadius.all(Radius.circular(14));
  static const BorderRadius radiusPill = BorderRadius.all(Radius.circular(999));

  /// Tipografía Display geométrica de alto impacto (reemplaza el serif genérico)
  static TextStyle editorialSerif({
    double fontSize = 26,
    Color color = textPrimary,
    FontWeight fontWeight = FontWeight.w900,
    double height = 1.05,
  }) {
    return TextStyle(
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: -0.9,
    );
  }

  /// Telemetría técnica estilo etiqueta streetwear (SKU, Drops, Stock)
  static TextStyle monoTelemetry({
    double fontSize = 10.5,
    Color color = textMuted,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 1.4,
  }) {
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );
  }
}
