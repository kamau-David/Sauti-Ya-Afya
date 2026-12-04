import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette: a pale clinical ground, deep teal ink, and the three hospital
/// triage-tag colours (red, amber, green) for urgency. Cobalt is the "voice"
/// accent. Translucent tints are written as ARGB constants, so no opacity
/// helpers are needed.
class Pal {
  static const chalk = Color(0xFFE8EDE9);
  static const paper = Color(0xFFFAFBF8);
  static const ink = Color(0xFF0F2A2B);
  static const slate = Color(0xFF52696A);
  static const rule = Color(0xFFD3DBD5);

  static const cobalt = Color(0xFF2B4ACB);
  static const cobaltSoft = Color(0x1A2B4ACB);

  static const urgent = Color(0xFFD4351C);
  static const medium = Color(0xFFE59A0B);
  static const low = Color(0xFF237A49);
  static const urgentSoft = Color(0x1FD4351C);

  /// Paper at 90% opacity, for labels that sit on top of the map.
  static const scrim = Color(0xE6FAFBF8);
}

Color urgencyColor(String? urgency) {
  switch (urgency) {
    case 'high':
      return Pal.urgent;
    case 'medium':
      return Pal.medium;
    case 'low':
      return Pal.low;
    default:
      return Pal.slate;
  }
}

String urgencyLabel(String? urgency) {
  switch (urgency) {
    case 'high':
      return 'Urgent';
    case 'medium':
      return 'Medium';
    case 'low':
      return 'Low';
    default:
      return 'Unknown';
  }
}

String ageLabel(String? age) {
  switch (age) {
    case 'infant':
      return 'Infant';
    case 'child':
      return 'Child';
    case 'adult':
      return 'Adult';
    case 'elderly':
      return 'Older adult';
    default:
      return 'Age unknown';
  }
}

String capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "diarrhea, vomiting" -> "Diarrhea, vomiting"
String joinSymptoms(List<String> symptoms) =>
    symptoms.isEmpty ? 'No symptoms listed' : capitalize(symptoms.join(', '));

// Fonts come from Google Fonts at run time. If they cannot be loaded (no
// internet, unknown name), the app falls back to the default font and keeps
// working.
TextStyle _font(String family, TextStyle fallback) {
  try {
    return GoogleFonts.getFont(family, textStyle: fallback);
  } catch (_) {
    return fallback;
  }
}

/// Atkinson Hyperlegible: made for legibility at a distance, which suits a
/// projector in a hall. It only comes in regular and bold.
TextStyle sans({
  double size = 14,
  bool bold = false,
  Color color = Pal.ink,
  double height = 1.35,
}) {
  return _font(
    'Atkinson Hyperlegible',
    TextStyle(
      fontSize: size,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: color,
      height: height,
    ),
  );
}

/// Newsreader: an editorial serif for the wordmark, the situation summary and
/// town names, like a health bulletin.
TextStyle serif({
  double size = 18,
  FontWeight weight = FontWeight.w600,
  Color color = Pal.ink,
  double height = 1.2,
}) {
  return _font(
    'Newsreader',
    TextStyle(fontSize: size, fontWeight: weight, color: color, height: height),
  );
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Pal.cobalt,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: Pal.chalk,
  );
}

/// A small coloured label in the style of a hospital triage tag.
class TriageTag extends StatelessWidget {
  const TriageTag({super.key, required this.urgency});

  final String? urgency;

  @override
  Widget build(BuildContext context) {
    final textColor = urgency == 'medium' ? Pal.ink : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: urgencyColor(urgency),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        urgencyLabel(urgency),
        style: sans(size: 12, bold: true, color: textColor, height: 1.3),
      ),
    );
  }
}
