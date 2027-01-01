// SPDX-License-Identifier: LGPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vnote_mobile/app/adaptive_workspace.dart';
import 'package:vnote_mobile/app/vnote_theme.dart';
import 'package:vnote_mobile/features/about/settings_sheet.dart';
import 'package:vnote_mobile/l10n/locale_settings.dart';

void main() {
  test('buildVNoteTheme exposes all five semantic palettes (including warmPaper), selected segmented colors, and HC border widths', () {
    final light = buildVNoteTheme(Brightness.light);
    final warmPaper = buildVNoteTheme(Brightness.light, warmPaper: true);
    final dark = buildVNoteTheme(Brightness.dark);
    final hcLight = buildVNoteTheme(Brightness.light, highContrast: true);
    final hcDark = buildVNoteTheme(Brightness.dark, highContrast: true);
    expect(warmPaper.extension<VNoteSemanticColors>()!.canvas, const Color(0xFFFBF8F3));
    expect(light.extension<VNoteSemanticColors>()!.controlBorder, const Color(0xFF77869B));
    expect(light.extension<VNoteSemanticColors>()!.borderWidth, 1.0);
    expect(dark.extension<VNoteSemanticColors>()!.controlBorder, const Color(0xFF718198));
    expect(dark.extension<VNoteSemanticColors>()!.borderWidth, 1.0);
    expect(hcLight.extension<VNoteSemanticColors>()!.borderWidth, 1.5);
    expect(hcLight.extension<VNoteSemanticColors>()!.canvas, const Color(0xFFFFFFFF));
    expect(hcDark.extension<VNoteSemanticColors>()!.borderWidth, 1.5);
    expect(hcDark.extension<VNoteSemanticColors>()!.canvas, const Color(0xFF000000));

    for (final theme in [light, dark, hcLight, hcDark]) {
      final tokens = theme.extension<VNoteSemanticColors>()!;
      final style = theme.segmentedButtonTheme.style!;
      expect(style.backgroundColor!.resolve({WidgetState.selected}), tokens.accent);
      expect(style.foregroundColor!.resolve({WidgetState.selected}), tokens.onAccent);
      expect(style.side!.resolve({})!.width, tokens.borderWidth);
    }
  });

  testWidgets('Settings sheet persists language via real channel contract, supports reduced motion, 2x text scale, and loads legal notices', (tester) async {
    const channel = MethodChannel('vnote.mobile/test_settings_sheet');
    var persistedChoice = 'system';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'getLocale':
              return persistedChoice;
            case 'setLocale':
              final args = (call.arguments as Map).cast<String, Object?>();
              expect(args.keys, ['locale']);
              persistedChoice = args['locale']! as String;
              return null;
            default:
              throw PlatformException(code: 'unexpected', message: call.method);
          }
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    final localeSettings = LocaleSettings(channel: channel);
    addTearDown(localeSettings.dispose);
    await localeSettings.initialize();
    expect(localeSettings.error, isNull);
    expect(localeSettings.choice, 'system');

    var appearance = const VNoteAppearance();
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      LocaleSettingsScope(
        settings: localeSettings,
        child: MaterialApp(
          theme: buildVNoteTheme(Brightness.light),
          darkTheme: buildVNoteTheme(Brightness.dark),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(375, 812),
              disableAnimations: true,
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showVNoteSettingsSheet(
                  context,
                  appearance: appearance,
                  onAppearanceChanged: (next) => appearance = next,
                  nativeNotices: 'Bundled native core notice v1',
                ),
                child: const Text('Open Settings'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    // Reduced motion opens sheet immediately without animation frames.
    expect(find.text('Settings'), findsOneWidget);
    final sheetContext = tester.element(find.text('Settings'));
    expect(MediaQuery.textScalerOf(sheetContext).scale(16), 32.0);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(appearance.themeMode, ThemeMode.dark);

    await tester.ensureVisible(find.text('High contrast'));
    await tester.tap(find.text('High contrast'));
    await tester.pump();
    expect(appearance.highContrast, isTrue);

    await tester.ensureVisible(find.text('Simplified Chinese'));
    await tester.tap(find.text('Simplified Chinese'));
    await tester.pumpAndSettle();
    expect(localeSettings.error, isNull);
    expect(localeSettings.choice, 'zh');
    expect(persistedChoice, 'zh');

    // Fresh LocaleSettings instance restores the persisted selection.
    final restored = LocaleSettings(channel: channel);
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.error, isNull);
    expect(restored.choice, 'zh');

    await tester.ensureVisible(find.text('Legal notices'));
    await tester.tap(find.text('Legal notices'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pump();
    expect(find.text('Flutter and plugin licenses'), findsOneWidget);
  });

  testWidgets('nested AdaptiveWorkspace and AdaptiveEditorPanes transitions at 999, 1000, 1319, 1320dp keep ValueKey element identity', (tester) async {
    const sourceKey = ValueKey('editor-source-slot');
    const previewKey = ValueKey('editor-preview-slot');

    Widget harness(double width) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 800)),
        child: SizedBox(
          width: width,
          height: 800,
          child: AdaptiveWorkspace(
            contextPane: const Text('Context'),
            child: AdaptiveEditorPanes(
              showPreview: true,
              source: const SizedBox(key: sourceKey, child: Text('Source')),
              preview: const SizedBox(key: previewKey, child: Text('Preview')),
            ),
          ),
        ),
      ),
    );

    await tester.binding.setSurfaceSize(const Size(999, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(harness(999));
    final initialSource = tester.element(find.byKey(sourceKey, skipOffstage: false));
    final initialPreview = tester.element(find.byKey(previewKey, skipOffstage: false));
    expect(find.text('Context'), findsNothing);
    expect(find.text('Source'), findsNothing);
    expect(find.text('Preview'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(harness(1000));
    expect(find.text('Context'), findsOneWidget);
    expect(find.text('Source'), findsNothing);
    expect(find.text('Preview'), findsOneWidget);
    expect(tester.element(find.byKey(sourceKey, skipOffstage: false)), same(initialSource));
    expect(tester.element(find.byKey(previewKey, skipOffstage: false)), same(initialPreview));

    await tester.binding.setSurfaceSize(const Size(1319, 800));
    await tester.pumpWidget(harness(1319));
    expect(find.text('Source'), findsNothing);
    expect(find.text('Preview'), findsOneWidget);
    expect(tester.element(find.byKey(sourceKey, skipOffstage: false)), same(initialSource));
    expect(tester.element(find.byKey(previewKey, skipOffstage: false)), same(initialPreview));

    await tester.binding.setSurfaceSize(const Size(1320, 800));
    await tester.pumpWidget(harness(1320));
    expect(find.text('Context'), findsOneWidget);
    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(tester.element(find.byKey(sourceKey)), same(initialSource));
    expect(tester.element(find.byKey(previewKey)), same(initialPreview));
  });

  testWidgets('AdaptiveEditorPanes supports 3-mode Edit/Split/Preview while preserving ValueKey identity', (tester) async {
    const sourceKey = ValueKey('mode-source');
    const previewKey = ValueKey('mode-preview');

    Widget harness(EditorPaneMode mode, double width) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 800)),
        child: SizedBox(
          width: width,
          height: 800,
          child: AdaptiveEditorPanes(
            paneMode: mode,
            source: const SizedBox(key: sourceKey, child: Text('Source')),
            preview: const SizedBox(key: previewKey, child: Text('Preview')),
          ),
        ),
      ),
    );

    await tester.binding.setSurfaceSize(const Size(1100, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(harness(EditorPaneMode.edit, 1100));
    final sourceEl = tester.element(find.byKey(sourceKey, skipOffstage: false));
    final previewEl = tester.element(find.byKey(previewKey, skipOffstage: false));
    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Preview'), findsNothing);

    await tester.pumpWidget(harness(EditorPaneMode.split, 1100));
    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(tester.element(find.byKey(sourceKey)), same(sourceEl));
    expect(tester.element(find.byKey(previewKey)), same(previewEl));

    await tester.pumpWidget(harness(EditorPaneMode.preview, 1100));
    expect(find.text('Source'), findsNothing);
    expect(find.text('Preview'), findsOneWidget);
    expect(tester.element(find.byKey(sourceKey, skipOffstage: false)), same(sourceEl));
    expect(tester.element(find.byKey(previewKey)), same(previewEl));

    // Narrow viewport (< 1000dp) falls back from Split to Preview-only without reparenting.
    await tester.binding.setSurfaceSize(const Size(800, 800));
    await tester.pumpWidget(harness(EditorPaneMode.split, 800));
    expect(find.text('Source'), findsNothing);
    expect(find.text('Preview'), findsOneWidget);
    expect(tester.element(find.byKey(sourceKey, skipOffstage: false)), same(sourceEl));
    expect(tester.element(find.byKey(previewKey)), same(previewEl));
  });
}
