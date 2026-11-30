import 'package:material_ui/material_ui.dart';

/// Safety colours. They mean "stale", "lost" or "alert" and look the same in
/// every theme, so a warning never changes with the theme.
class VxColors {
  static const warning = Color(0xFFFFB300);
  static const danger = Color(0xFFFF3D3D);
  static const ok = Color(0xFF00E676);

  /// Text on the filled safety colours above.
  static const onAlert = Color(0xFF000000);

  /// The ON PREDICTION chip.
  static const predictionOn = Color(0xFF00E5FF);

  /// Old ("last known") and alert numbers sit on this fixed dark panel in every
  /// theme, so the fixed colours read the same on light and dark themes.
  static const alertSurface = Color(0xFF141414);
  static const alertText = Color(0xFFF5F5F5);
  static const staleText = Color(0xFF9E9E9E);
}

/// The colours of one theme. Read it with `context.vx`.
class VxTheme extends ThemeExtension<VxTheme> {
  final String id;
  final String name;
  final Brightness brightness;
  final Color window, panel, surface, surfaceHover, surfaceActive, outline;
  final Color text, secondary, dim;
  final Color accent, accentHover, onAccent;
  final Color danger, warning;

  /// Only some theme files have these.
  final Color? overlay, shadow, tint;

  const VxTheme({
    required this.id,
    required this.name,
    required this.brightness,
    required this.window,
    required this.panel,
    required this.surface,
    required this.surfaceHover,
    required this.surfaceActive,
    required this.outline,
    required this.text,
    required this.secondary,
    required this.dim,
    required this.accent,
    required this.accentHover,
    required this.onAccent,
    required this.danger,
    required this.warning,
    this.overlay,
    this.shadow,
    this.tint,
  });

  bool get isDark => brightness == Brightness.dark;

  // Theme files have no green and no second chart colour, so these come from
  // the light/dark base: bright on dark themes, deep on light ones.
  Color get ok => isDark ? const Color(0xFF00E676) : const Color(0xFF1B7F3B);
  Color get predicted => isDark ? const Color(0xFFB388FF) : const Color(0xFF7B1FA2);

  /// The original Vector look: black, high contrast, for sunlight.
  static const dark = VxTheme(
    id: 'dark',
    name: 'Dark',
    brightness: Brightness.dark,
    window: Color(0xFF000000),
    panel: Color(0xFF141414),
    surface: Color(0xFF141414),
    surfaceHover: Color(0xFF1F1F1F),
    surfaceActive: Color(0xFF2A2A2A),
    outline: Color(0xFF2A2A2A),
    text: Color(0xFFF5F5F5),
    secondary: Color(0xFF9E9E9E),
    dim: Color(0xFF757575),
    accent: Color(0xFF00E5FF),
    accentHover: Color(0xFF66F0FF),
    onAccent: Color(0xFF000000),
    danger: Color(0xFFFF3D3D),
    warning: Color(0xFFFFB300),
  );

  /// White, high contrast. Every text colour is at least 5:1 on white.
  static const light = VxTheme(
    id: 'light',
    name: 'Light',
    brightness: Brightness.light,
    window: Color(0xFFFFFFFF),
    panel: Color(0xFFF3F4F6),
    surface: Color(0xFFECEEF1),
    surfaceHover: Color(0xFFE2E5E9),
    surfaceActive: Color(0xFFD5D9DE),
    outline: Color(0xFF9AA1AA),
    text: Color(0xFF0B0B0B),
    secondary: Color(0xFF3D4249),
    dim: Color(0xFF5F6670),
    accent: Color(0xFF0057B8),
    accentHover: Color(0xFF00468F),
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    warning: Color(0xFF8A5000),
  );

  @override
  VxTheme copyWith() => this;

  // Themes switch at once; there is nothing worth blending.
  @override
  VxTheme lerp(VxTheme? other, double t) => other == null || t < 0.5 ? this : other;
}

extension VxThemeOf on BuildContext {
  VxTheme get vx => Theme.of(this).extension<VxTheme>() ?? VxTheme.dark;
}

ThemeData buildVectorTheme([VxTheme t = VxTheme.dark]) {
  final scheme = ColorScheme(
    brightness: t.brightness,
    primary: t.accent,
    onPrimary: t.onAccent,
    secondary: t.accent,
    onSecondary: t.onAccent,
    secondaryContainer: t.surfaceActive,
    onSecondaryContainer: t.text,
    error: t.danger,
    onError: t.window,
    surface: t.panel,
    onSurface: t.text,
    onSurfaceVariant: t.secondary,
    surfaceContainerLowest: t.window,
    surfaceContainerLow: t.surface,
    surfaceContainer: t.surface,
    surfaceContainerHigh: t.surfaceHover,
    surfaceContainerHighest: t.surfaceActive,
    outline: t.outline,
    outlineVariant: t.outline,
    shadow: t.shadow ?? Colors.black,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.window,
    extensions: [t],
    textTheme: TextTheme(
      displayLarge: TextStyle(fontSize: 64, fontWeight: FontWeight.w800, color: t.text),
      displayMedium: TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: t.text),
      headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: t.text),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: t.text),
      bodyLarge: TextStyle(fontSize: 20, color: t.text),
      bodyMedium: TextStyle(fontSize: 18, color: t.text),
      labelLarge: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ),
  );
}

/// Short text on a filled safety colour (black on amber, red or green). Looks
/// the same in every theme.
class AlertBadge extends StatelessWidget {
  final String text;
  final Color color;
  final TextStyle? style;
  const AlertBadge(this.text, {super.key, required this.color, this.style});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
          child: Text(text,
              style: (style ?? Theme.of(context).textTheme.bodyLarge)
                  ?.copyWith(color: VxColors.onAlert, fontWeight: FontWeight.w800)),
        ),
      );
}
