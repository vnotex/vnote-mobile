// SPDX-License-Identifier: LGPL-3.0-only
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/vnote_theme.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/locale_settings.dart';
import 'license_sheet.dart';

Future<void> showVNoteSettingsSheet(
  BuildContext context, {
  required VNoteAppearance appearance,
  required ValueChanged<VNoteAppearance>? onAppearanceChanged,
  required String nativeNotices,
}) {
  final reducedMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    sheetAnimationStyle: AnimationStyle(
      duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 250),
      reverseDuration: reducedMotion ? Duration.zero : const Duration(milliseconds: 180),
    ),
    builder: (context) => _VNoteSettingsSheet(
      initialAppearance: appearance,
      onAppearanceChanged: onAppearanceChanged,
      nativeNotices: nativeNotices,
    ),
  );
}

class _VNoteSettingsSheet extends StatefulWidget {
  const _VNoteSettingsSheet({
    required this.initialAppearance,
    required this.onAppearanceChanged,
    required this.nativeNotices,
  });

  final VNoteAppearance initialAppearance;
  final ValueChanged<VNoteAppearance>? onAppearanceChanged;
  final String nativeNotices;

  @override
  State<_VNoteSettingsSheet> createState() => _VNoteSettingsSheetState();
}

class _VNoteSettingsSheetState extends State<_VNoteSettingsSheet> {
  late VNoteAppearance _appearance = widget.initialAppearance;

  void _update(VNoteAppearance next) {
    final callback = widget.onAppearanceChanged;
    if (callback == null) return;
    setState(() => _appearance = next);
    callback(next);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final tokens = VNoteSemanticColors.of(context);
    final localeSettings = LocaleSettingsScope.maybeOf(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.text('Settings'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: strings.text('Close'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              strings.text('Appearance'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: true,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(strings.text('System')),
                  icon: const Icon(Icons.brightness_auto_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(strings.text('Light')),
                  icon: const Icon(Icons.light_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(strings.text('Dark')),
                  icon: const Icon(Icons.dark_mode_outlined),
                ),
              ],
              selected: {_appearance.themeMode},
              onSelectionChanged: widget.onAppearanceChanged == null
                  ? null
                  : (selection) => _update(
                      _appearance.copyWith(themeMode: selection.first),
                    ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.text('High contrast')),
              subtitle: Text(
                strings.text('Increases text, icon, and border contrast.'),
              ),
              value: _appearance.highContrast,
              onChanged: widget.onAppearanceChanged == null
                  ? null
                  : (value) => _update(
                      _appearance.copyWith(highContrast: value),
                    ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.text('Warm paper')),
              subtitle: Text(
                strings.text('Softer paper-toned light app surfaces for calm browsing.'),
              ),
              value: _appearance.warmPaper,
              onChanged: widget.onAppearanceChanged == null
                  ? null
                  : (value) => _update(
                      _appearance.copyWith(warmPaper: value),
                    ),
            ),
            if (localeSettings != null) ...[
              const Divider(height: 24),
              AnimatedBuilder(
                animation: localeSettings,
                builder: (context, _) {
                  final lStrings = AppStrings.of(context);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        lStrings.text('Language'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        showSelectedIcon: true,
                        segments: [
                          ButtonSegment(
                            value: 'system',
                            label: Text(lStrings.text('System language')),
                          ),
                          ButtonSegment(
                            value: 'en',
                            label: Text(lStrings.text('English')),
                          ),
                          ButtonSegment(
                            value: 'zh',
                            label: Text(lStrings.text('Simplified Chinese')),
                          ),
                        ],
                        selected: {localeSettings.choice},
                        onSelectionChanged: localeSettings.busy
                            ? null
                            : (selection) => unawaited(
                                localeSettings.setChoice(selection.first),
                              ),
                      ),
                      if (localeSettings.error != null) ...[
                        const SizedBox(height: 8),
                        SelectableText(
                          lStrings.message(localeSettings.error),
                          style: TextStyle(color: tokens.destructive),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
            const Divider(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline),
              title: Text(strings.text('Legal notices')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showNotebookLicenses(context, widget.nativeNotices),
            ),
          ],
        ),
      ),
    );
  }
}
