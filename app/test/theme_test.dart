import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vector/link/link_controller.dart';
import 'package:vector/main.dart';
import 'package:vector/screens/hud_screen.dart';
import 'package:vector/services.dart';
import 'package:vector/settings.dart';
import 'package:vector/storage/flight_store.dart';
import 'package:vector/storage/recorder.dart';
import 'package:vector/theme.dart';
import 'package:vector/theme_catalog.dart';

import 'helpers.dart';

/// Written separately from the app's parser on purpose: #RRGGBB or #RRGGBBAA
/// (alpha last) to Flutter's 0xAARRGGBB.
int expectedArgb(String hex) {
  final h = hex.substring(1);
  final alpha = h.length == 8 ? h.substring(6) : 'FF';
  return int.parse('$alpha${h.substring(0, 6)}', radix: 16);
}

Map<String, Color?> colorsOf(VxTheme t) => {
      'window': t.window,
      'panel': t.panel,
      'surface': t.surface,
      'surface_hover': t.surfaceHover,
      'surface_active': t.surfaceActive,
      'outline': t.outline,
      'text': t.text,
      'secondary': t.secondary,
      'dim': t.dim,
      'accent': t.accent,
      'accent_hover': t.accentHover,
      'on_accent': t.onAccent,
      'danger': t.danger,
      'warning': t.warning,
      'overlay': t.overlay,
      'shadow': t.shadow,
      'tint': t.tint,
    };

/// A pretend asset folder, to try broken and missing theme files.
class FakeBundle extends CachingAssetBundle {
  final Map<String, String> files;
  FakeBundle(this.files);

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

Services servicesWith(ThemeCatalog themes, AppSettings settings) {
  final link = LinkController(tick: false);
  final store = FlightStore(Directory('${Directory.systemTemp.path}/vector_theme_test_unused'));
  return Services(
      link: link, settings: settings, store: store, recorder: Recorder(store: store, link: link), themes: themes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ThemeCatalog catalog;
  setUpAll(() async => catalog = await ThemeCatalog.load());

  test('every theme file is read exactly as written, including RRGGBBAA', () {
    for (final id in themeFiles) {
      final source = File('assets/themes/$id.json').readAsStringSync();
      final json = jsonDecode(source) as Map<String, dynamic>;
      final theme = parseThemeJson(id, source);
      final read = colorsOf(theme);
      final colors = json['colors'] as Map<String, dynamic>;
      expect(colors.length, greaterThanOrEqualTo(14), reason: id);
      for (final MapEntry(:key, :value) in colors.entries) {
        expect(read.containsKey(key), isTrue, reason: '$id has a colour key the app does not read: $key');
        expect(read[key]!.toARGB32(), expectedArgb(value as String), reason: '$id $key');
      }
      for (final key in read.keys) {
        if (!colors.containsKey(key)) expect(read[key], isNull, reason: '$id $key');
      }
      expect(theme.isDark, json['base'] == 'dark', reason: id);
    }
  });

  test('Kanagawa Lotus Min: 8-digit colours have alpha last', () {
    final t = parseThemeJson('Kanagawa_Lotus_Min', File('assets/themes/Kanagawa_Lotus_Min.json').readAsStringSync());
    expect(t.overlay, const Color(0x38545464)); // #54546438
    expect(t.shadow, const Color(0x203D3A30)); // #3D3A3020
    expect(t.tint, const Color(0x1288769E)); // #88769E12
    expect(t.window, const Color(0xFFF2ECDA)); // upper-case hex
    expect(parseHexColor('#1e1e2e'), const Color(0xFF1E1E2E));
  });

  test('twelve themes in the menu, in the planned order, with nothing skipped', () {
    expect(catalog.problems, isEmpty);
    expect([for (final t in catalog.themes) t.name], [
      'Light', 'Dark', 'Catppuccin Latte', 'Catppuccin', 'Gruvbox Light', 'Nord', 'Ristretto', 'Rose Pine Dawn',
      'Rose Pine Moon', 'Rose Pine', 'Tokyo Night', 'Kanagawa Lotus Min',
    ]);
    expect(catalog.byId('dark'), same(VxTheme.dark));
    expect(catalog.byId('no such theme'), same(VxTheme.dark));
  });

  test('a broken or missing theme file is skipped with one line; the rest still load', () async {
    final good = File('assets/themes/Catppuccin.json').readAsStringSync();
    final files = {for (final id in themeFiles) 'assets/themes/$id.json': good};
    files['assets/themes/Nord.json'] = '{ "base": "dark", "colors": {';
    files['assets/themes/Ristretto.json'] = good.replaceFirst('"panel"', '"pannel"');
    files['assets/themes/Tokyo_Night.json'] = good.replaceFirst('#1e1e2e', '#12');
    files['assets/themes/Gruvbox_Light.json'] = good.replaceFirst('"dark"', '"dusk"');
    files.remove('assets/themes/Rose_Pine.json');
    final c = await ThemeCatalog.load(bundle: FakeBundle(files));
    expect(c.themes.length, 12 - 5);
    expect(c.problems, [
      'Gruvbox_Light.json was skipped: "base" must be "light" or "dark".',
      'Nord.json was skipped: not valid JSON.',
      'Ristretto.json was skipped: missing colour "panel".',
      'Rose_Pine.json was skipped: file not found.',
      'Tokyo_Night.json was skipped: "#12" is not a #RRGGBB colour.',
    ]);
    expect(c.byId('Nord'), same(VxTheme.dark)); // a saved choice that broke shows Dark
    expect(c.byId('light'), same(VxTheme.light));
  });

  test('the theme choice survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await AppSettings.load();
    expect(a.themeId, 'dark');
    a.themeId = 'Rose_Pine_Moon';
    await Future.delayed(Duration.zero);
    final b = await AppSettings.load();
    expect(b.themeId, 'Rose_Pine_Moon');
  });

  testWidgets('the app builds with each theme and switches at once, no restart', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    final settings = AppSettings();
    final s = servicesWith(catalog, settings);
    await tester.pumpWidget(VectorApp(services: s));
    s.link.handleFrame(makeFrame(baroAltCm: 12345));
    for (final t in catalog.themes) {
      settings.themeId = t.id;
      await tester.pump();
      final ctx = tester.element(find.text('ALTITUDE (above pad)'));
      expect(Theme.of(ctx).scaffoldBackgroundColor, t.window, reason: t.name);
      expect(ctx.vx, same(t));
      // Big live numbers are drawn in the theme's main text colour.
      expect(tester.widget<Text>(find.text('123.5 m').first).style!.color, t.text, reason: t.name);
      expect(tester.takeException(), isNull, reason: t.name);
    }
    await tester.binding.setSurfaceSize(const Size(1280, 4000)); // the whole Pre-flight list fits
    await tester.tap(find.text('Pre-flight'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('themeSetting')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme_Nord')));
    await tester.pumpAndSettle();
    expect(settings.themeId, 'Nord');
    expect(Theme.of(tester.element(find.byKey(const Key('themeSetting')))).scaffoldBackgroundColor,
        catalog.byId('Nord').window);
    s.link.dispose();
  });

  testWidgets('STALE, LOST, the No link chip and last-known tiles look identical in every theme', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    var now = 0;
    final settings = AppSettings();

    Future<List<Object?>> capture(VxTheme theme) async {
      final link = LinkController(nowMs: () => now, tick: false);
      now = 0;
      await tester.pumpWidget(MaterialApp(
        theme: buildVectorTheme(theme),
        themeAnimationDuration: Duration.zero, // otherwise the old theme is still showing
        home: Scaffold(
          body: ListenableBuilder(
            listenable: link,
            builder: (context, _) => ListView(children: [
              StaleBanner(link: link, settings: settings),
              HudPanel(link: link, settings: settings),
            ]),
          ),
        ),
      ));
      link.handleFrame(makeFrame(baroAltCm: 12345, fixType: 0, sats: 0));
      Container around(Finder f) =>
          tester.widget<Container>(find.ancestor(of: f, matching: find.byType(Container)).first);
      Color? textColor(Finder f) => tester.widget<Text>(f.first).style?.color;
      BoxDecoration tile(String label) => around(find.text(label)).decoration! as BoxDecoration;

      now = 6000;
      link.notifyListeners();
      await tester.pump();
      // Make sure this theme really is the one on screen before comparing.
      final ctx = tester.element(find.text('ALTITUDE (above pad)'));
      expect(ctx.vx, same(theme));
      expect(Theme.of(ctx).scaffoldBackgroundColor, theme.window);
      final stale = [
        around(find.text('STALE: no packet for 6 s')).color,
        textColor(find.text('STALE: no packet for 6 s')),
        textColor(find.text('last known')),
        textColor(find.text('123.5 m')),
        tile('ALTITUDE (above pad)').color,
        tile('ALTITUDE (above pad)').border,
        tile('SINCE LAST PACKET').color,
        textColor(find.text('NO GPS FIX')),
      ];
      now = 31000;
      link.notifyListeners();
      await tester.pump();
      final lost = [around(find.text('LOST: no packet for 31 s')).color, tile('SINCE LAST PACKET').border];
      await tester.tap(find.byKey(const Key('dismissWarning')));
      await tester.pump();
      final chip = [(around(find.text('No link 0:31')).decoration! as BoxDecoration).color, textColor(find.text('No link 0:31'))];
      link.dispose();
      return [...stale, ...lost, ...chip];
    }

    final reference = await capture(VxTheme.dark);
    expect(reference.first, VxColors.warning);
    expect(reference[8], VxColors.danger);
    for (final t in catalog.themes) {
      expect(await capture(t), reference, reason: t.name);
    }
  });
}
