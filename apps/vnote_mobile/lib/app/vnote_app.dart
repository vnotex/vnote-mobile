// SPDX-License-Identifier: LGPL-3.0-only
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/app_strings.dart';
import '../l10n/locale_settings.dart';
import 'adaptive_workspace.dart';
import 'vnote_theme.dart';
import '../features/share/share_inbox_panel.dart';

import '../features/editor/notebook_editor.dart';
import '../features/library/notebook_browser.dart';
import '../features/library/notebook_library_screen.dart';
import '../services/notebook_library.dart';
import '../services/notebook_workspace.dart';
import '../services/web_surface_platform.dart';

// A dependency token, not a process-global notebook or native-core singleton.
final _libraryProvider = Provider<NotebookLibrary>(
  (ref) => throw StateError('NotebookLibrary must be constructor-injected.'),
);

/// Owns the injected notebook library for this application lifetime.
class VNoteApp extends StatefulWidget {
  const VNoteApp({required this.library, super.key});

  final NotebookLibrary library;

  @override
  State<VNoteApp> createState() => _VNoteAppState();
}

class _VNoteAppState extends State<VNoteApp> with WidgetsBindingObserver {
  VNoteAppearance _appearance = const VNoteAppearance();
  late final WebSurfacePlatform _surfaces;
  late final LocaleSettings _localeSettings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.library.setForeground(WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);
    _surfaces = WebSurfacePlatform();
    _localeSettings = LocaleSettings();
    unawaited(_localeSettings.initialize());
    unawaited(widget.library.initialize());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _localeSettings.dispose();
    widget.library.dispose();
    unawaited(widget.library.shutdown().then((_) => _surfaces.shutdown()).catchError((Object _) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.library.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [_libraryProvider.overrideWithValue(widget.library)],
    child: LocaleSettingsScope(
      settings: _localeSettings,
      child: AnimatedBuilder(
        animation: _localeSettings,
        builder: (context, _) => MaterialApp(
      title: 'VNote Mobile',
      locale: _localeSettings.locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeResolutionCallback: (locale, supported) =>
          locale?.languageCode == 'zh' ? const Locale('zh', 'CN') : const Locale('en'),
      debugShowCheckedModeBanner: false,
      theme: buildVNoteTheme(Brightness.light, highContrast: _appearance.highContrast, warmPaper: _appearance.warmPaper),
      darkTheme: buildVNoteTheme(Brightness.dark, highContrast: _appearance.highContrast),
      highContrastTheme: buildVNoteTheme(Brightness.light, highContrast: true),
      highContrastDarkTheme: buildVNoteTheme(Brightness.dark, highContrast: true),
      themeMode: _appearance.themeMode,
      themeAnimationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      home: Consumer(
        builder: (context, ref, _) {
          final library = ref.watch(_libraryProvider);
          return ValueListenableBuilder<NotebookLibraryState>(
            valueListenable: library,
            builder: (context, libraryState, _) {
              final workspace = libraryState.workspace;
              if (workspace == null) {
                return AdaptiveWorkspace(
                  contextPane: _contextPane(context),
                  child: NotebookLibraryScreen(
                    key: ObjectKey(library),
                    library: library,
                    appearance: _appearance,
                    onAppearanceChanged: (next) => setState(() => _appearance = next),
                  ),
                );
              }
              return ValueListenableBuilder<NotebookWorkspaceState>(
                key: ObjectKey(workspace),
                valueListenable: workspace,
                builder: (context, state, _) => AdaptiveWorkspace(
                  contextPane: _contextPane(context,
                    notebookName: state.directory?.notebookName ?? state.session?.value.note?.notebookName,
                    notePath: state.session?.value.note?.path,
                    editing: state.session != null),
                  child: state.session == null
                    ? NotebookBrowser(
                        key: ObjectKey(workspace),
                        workspace: workspace,
                        onShowInbox: () => showModalBottomSheet<void>(
                          context: context, isScrollControlled: true, useSafeArea: true,
                          builder: (context) => FractionallySizedBox(heightFactor: 0.9,
                            child: SingleChildScrollView(padding: EdgeInsets.only(
                              bottom: MediaQuery.viewInsetsOf(context).bottom),
                              child: ShareInboxPanel(library: library, showOperationErrors: true)))),
                        transferReserved: libraryState.transferReserved,
                        onImportFiles: (directory, kind, name) => library
                            .importFiles(workspace, directory, kind, name),
                        appearance: _appearance,
                        onAppearanceChanged: (next) => setState(() => _appearance = next),
                        onShowNotebooks: () =>
                            unawaited(library.returnToLibrary(workspace)),
                      )
                    : NotebookEditor(
                        key: ObjectKey(state.session),
                        workspace: workspace,
                        library: library,
                        surfaces: _surfaces,
                        session: state.session!,
                        appearance: _appearance,
                        onAppearanceChanged: (next) => setState(() => _appearance = next),
                      ),
                ),
              );
            },
          );
        },
      ),
    ),
      ),
    ),
  );

  Widget _contextPane(BuildContext context, {
    String? notebookName, String? notePath, bool editing = false,
  }) {
    final strings = AppStrings.of(context);
    final tokens = VNoteSemanticColors.of(context);
    return Semantics(
      label: strings.text('Read-only context'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.text('Notebook context'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (notebookName != null) ...[
            const SizedBox(height: 16),
            SelectableText(
              notebookName,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
          if (notePath != null) ...[
            const SizedBox(height: 12),
            Text(
              strings.text('Current note'),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.mutedForeground,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(notePath),
          ],
          const SizedBox(height: 16),
          Text(
            strings.text(
              editing
                  ? 'Close the note to browse folders. Unsaved source must be saved, retained as a draft, or explicitly discarded.'
                  : 'Only one notebook owner is active. Incoming shares and retained transfers are reconciled before notebook writes.',
            ),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: tokens.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
