import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Beckett's theme files in `assets/themes/`, in menu order (after Light and Dark).
const themeFiles = [
  'Catppuccin_Latte',
  'Catppuccin',
  'Gruvbox_Light',
  'Nord',
  'Ristretto',
  'Rose_Pine_Dawn',
  'Rose_Pine_Moon',
  'Rose_Pine',
  'Tokyo_Night',
  'Kanagawa_Lotus_Min',
];

const _requiredKeys = [
  'window', 'panel', 'surface', 'surface_hover', 'surface_active', 'outline', 'text', 'secondary', 'dim',
  'accent', 'accent_hover', 'on_accent', 'danger', 'warning',
];

/// `#RRGGBB`, or `#RRGGBBAA` with alpha last (CSS order, not Flutter's AARRGGBB).
Color parseHexColor(String s) {
  final m = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').firstMatch(s.trim());
  if (m == null) throw FormatException('"$s" is not a #RRGGBB colour');
  final hex = m.group(1)!;
  final rgb = int.parse(hex.substring(0, 6), radix: 16);
  final alpha = hex.length == 8 ? int.parse(hex.substring(6), radix: 16) : 0xFF;
  return Color((alpha << 24) | rgb);
}

/// One theme file: `{"base": "light" | "dark", "colors": {...}}`. Throws a
/// FormatException with a plain reason if anything is missing or wrong.
VxTheme parseThemeJson(String id, String source) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException {
    throw const FormatException('not valid JSON');
  }
  if (json is! Map || json['colors'] is! Map) throw const FormatException('no "colors" section');
  final base = json['base'];
  if (base != 'light' && base != 'dark') throw const FormatException('"base" must be "light" or "dark"');
  final colors = json['colors'] as Map;
  Color? read(String key, {bool required = true}) {
    final v = colors[key];
    if (v == null && !required) return null;
    if (v is! String) throw FormatException('missing colour "$key"');
    return parseHexColor(v);
  }

  final c = {for (final k in _requiredKeys) k: read(k)!};
  return VxTheme(
    id: id,
    name: id.replaceAll('_', ' '),
    brightness: base == 'dark' ? Brightness.dark : Brightness.light,
    window: c['window']!,
    panel: c['panel']!,
    surface: c['surface']!,
    surfaceHover: c['surface_hover']!,
    surfaceActive: c['surface_active']!,
    outline: c['outline']!,
    text: c['text']!,
    secondary: c['secondary']!,
    dim: c['dim']!,
    accent: c['accent']!,
    accentHover: c['accent_hover']!,
    onAccent: c['on_accent']!,
    danger: c['danger']!,
    warning: c['warning']!,
    overlay: read('overlay', required: false),
    shadow: read('shadow', required: false),
    tint: read('tint', required: false),
  );
}

/// Every theme the app can show. Light and Dark are built in and always there.
class ThemeCatalog {
  final List<VxTheme> themes;

  /// One line per theme file that was skipped.
  final List<String> problems;

  ThemeCatalog._(this.themes, this.problems);

  factory ThemeCatalog.builtIn() => ThemeCatalog._(const [VxTheme.light, VxTheme.dark], const []);

  /// An unknown or skipped theme falls back to Dark.
  VxTheme byId(String id) => themes.firstWhere((t) => t.id == id, orElse: () => VxTheme.dark);

  static Future<ThemeCatalog> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final themes = <VxTheme>[VxTheme.light, VxTheme.dark];
    final problems = <String>[];
    for (final id in themeFiles) {
      try {
        themes.add(parseThemeJson(id, await b.loadString('assets/themes/$id.json')));
      } catch (e) {
        final reason = e is FormatException ? e.message : 'file not found';
        problems.add('$id.json was skipped: $reason.');
        debugPrint('Theme ${problems.last}');
      }
    }
    return ThemeCatalog._(themes, problems);
  }
}
