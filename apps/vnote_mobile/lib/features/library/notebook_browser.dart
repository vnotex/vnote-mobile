// SPDX-License-Identifier: LGPL-3.0-only
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vxcore_bridge/vxcore_bridge.dart';

import '../../l10n/app_strings.dart';
import '../../app/adaptive_workspace.dart';
import '../../app/vnote_theme.dart';
import '../../services/notebook_workspace.dart';
import '../../services/document_transfer_platform.dart';
import '../about/settings_sheet.dart';
import '../sync/notebook_sync_panel.dart';
import '../../services/notebook_sync.dart';

class NotebookBrowser extends StatefulWidget {
  const NotebookBrowser({
    required this.workspace,
    required this.onShowInbox,
    required this.onShowNotebooks,
    required this.transferReserved,
    required this.onImportFiles,
    this.appearance = const VNoteAppearance(),
    this.onAppearanceChanged,
    super.key,
  });

  final NotebookWorkspace workspace;
  final VoidCallback onShowInbox;
  final VNoteAppearance appearance;
  final ValueChanged<VNoteAppearance>? onAppearanceChanged;
  final VoidCallback onShowNotebooks;
  final bool transferReserved;
  final Future<void> Function(CoreDirectory, DocumentImportKind, String)
  onImportFiles;

  @override
  State<NotebookBrowser> createState() => _NotebookBrowserState();
}

class _NotebookBrowserState extends State<NotebookBrowser> {
  NotebookWorkspace get _workspace => widget.workspace;
  bool _showSearch = false;

  void _closeSearch() {
    _workspace.clearSearch();
    setState(() => _showSearch = false);
  }

  bool _stillCurrent(CoreDirectory directory) =>
      mounted &&
      identical(_workspace.value.directory, directory) &&
      _workspace.value.canMutate;

  Future<String?> _nameDialog({
    required String title,
    String initial = '',
    bool note = false,
    bool notebook = false,
  }) => showDialog<String>(
    context: context,
    builder: (context) => _NameDialog(
      title: title,
      initial: initial,
      note: note,
      notebook: notebook,
    ),
  );

  Future<void> _create({required bool folder}) async {
    final directory = _workspace.value.directory!;
    final name = await _nameDialog(
      title: folder ? AppStrings.of(context).text('New folder') : AppStrings.of(context).text('New note'),
      note: !folder,
    );
    if (name == null || !_stillCurrent(directory)) return;
    if (folder) {
      await _workspace.createFolder(name);
    } else {
      await _workspace.createNote(name);
    }
  }

  Future<void> _importFiles(DocumentImportKind kind) async {
    final directory = _workspace.value.directory;
    if (directory == null ||
        !_stillCurrent(directory) ||
        widget.transferReserved) {
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        title: AppStrings.of(context).text('Import into {value}', {'value': (directory.path == '.' ? '/' : directory.path).toString()}),
        initial: AppStrings.of(context).text('Imported files'),
        note: false,
        detail:
            AppStrings.of(context).text('Everything selected goes into one new child folder with this name. Original paths and bytes are preserved; new node IDs are generated. VNote-ID links are not rewritten and remote links are not fetched. Choose a containing folder or ZIP for Markdown with sibling assets. Notebook backups use Import notebook instead. The library will show the retained source before you prepare and apply it.'),
      ),
    );
    if (name == null || !_stillCurrent(directory) || widget.transferReserved) {
      return;
    }
    await widget.onImportFiles(directory, kind, name);
  }

  Future<void> _renameNotebook(CoreDirectory directory) async {
    if (!_stillCurrent(directory)) return;
    final name = await _nameDialog(
      title: AppStrings.of(context).text('Rename notebook'),
      initial: directory.notebookName,
      notebook: true,
    );
    if (name == null || !_stillCurrent(directory)) return;
    await _workspace.renameNotebook(name);
  }

  Future<void> _action(CoreEntry entry, String action) async {
    final directory = _workspace.value.directory!;
    switch (action) {
      case 'tags':
        final saved = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => _TagDialog(workspace: _workspace, entry: entry),
        );
        if (saved == true && mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(AppStrings.of(context).text('Tags saved.'))));
        }
      case 'rename':
        final name = await _nameDialog(title: AppStrings.of(context).text('Rename'), initial: entry.name);
        if (name != null && _stillCurrent(directory)) {
          await _workspace.rename(entry, name);
        }
      case 'move':
        final destination = await showDialog<String>(
          context: context,
          builder: (context) => _FolderPicker(
            workspace: _workspace,
            source: entry,
            sourcePath: _childPath(directory.path, entry.name),
          ),
        );
        if (destination != null && _stillCurrent(directory)) {
          await _workspace.move(entry, destination);
        }
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(scrollable: true, 
            title: Text(AppStrings.of(context).text('Delete “{name}”?', {'name': (entry.name).toString()})),
            content: Text(
              AppStrings.of(context).text('{value}The core tries to recycle deleted content, but may permanently delete it if recycling fails. This app does not provide undo or restore.', {'value': (entry.isFolder ? AppStrings.of(context).text('This includes the folder and its contents. ') : '').toString()}),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppStrings.of(context).text('Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(AppStrings.of(context).text('Delete')),
              ),
            ],
          ),
        );
        if (confirmed == true && _stillCurrent(directory)) {
          await _workspace.delete(entry);
        }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<NotebookWorkspaceState>(
    valueListenable: _workspace,
    builder: (context, state, _) {
      final directory = state.directory;
      final mutation = state.mutation;
      final messages = <String>[
        if (state.error != null) state.error!,
        if (mutation != null && mutation.applied)
          mutation.refreshError == null ? AppStrings.of(context).text('Change applied.') : AppStrings.of(context).text('Change applied, but the folder could not be refreshed. It was not rolled back.'),
        if (mutation?.error != null) AppStrings.of(context).text('Change failed: {error}', {'error': (AppStrings.of(context).message(mutation!.error)).toString()}),
        if (mutation?.refreshError != null)
          AppStrings.of(context).text('Refresh failed: {refreshError}', {'refreshError': (AppStrings.of(context).message(mutation!.refreshError)).toString()}),
        if (state.stale && directory != null) AppStrings.of(context).text('This is the last known folder listing. Refresh before changing or opening notes.'),
      ];
      return PopScope<Object?>(
        canPop: !_showSearch && !state.busy && directory?.parentId == null,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (_showSearch) {
            _closeSearch();
          } else if (state.canBrowse && directory?.parentId != null) {
            unawaited(_workspace.navigate(directory!.parentId));
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(directory?.notebookName ?? AppStrings.of(context).text('Notebook')),
            leading: IconButton(
              tooltip: AppStrings.of(context).text('Notebooks'),
              onPressed: !state.busy && !state.closed ? widget.onShowNotebooks : null,
              icon: const Icon(Icons.library_books_outlined),
            ),
            actions: [
              IconButton(
                tooltip: AppStrings.of(context).text('Search notebook'),
                onPressed: state.canMutate && !_showSearch
                    ? () => setState(() => _showSearch = true)
                    : null,
                icon: const Icon(Icons.search_outlined),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: AppStrings.of(context).text('WebDAV synchronization'),
                onPressed: state.closed
                    ? null
                    : () => showNotebookSyncPanel(context, _workspace.synchronization),
                icon: const Icon(Icons.sync),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: AppStrings.of(context).text('More options'),
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  switch (value) {
                    case 'rename':
                      if (state.canMutate && directory != null) {
                        unawaited(_renameNotebook(directory));
                      }
                    case 'settings':
                      final notices = _workspace.nativeNotices;
                      unawaited(
                        showVNoteSettingsSheet(
                          context,
                          appearance: widget.appearance,
                          onAppearanceChanged: widget.onAppearanceChanged,
                          nativeNotices: notices.isNotEmpty
                              ? notices
                              : CoreNotebook.readNativeNotices(),
                        ),
                      );
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    value: 'rename',
                    enabled: state.canMutate && directory != null,
                    child: Text(AppStrings.of(context).text('Rename notebook')),
                  ),
                  PopupMenuItem<String>(
                    value: 'settings',
                    child: Text(AppStrings.of(context).text('Settings and legal')),
                  ),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final strings = AppStrings.of(context);
                final tokens = VNoteSemanticColors.of(context);
                final wideViewport =
                    MediaQuery.sizeOf(context).width >= workspaceWideBreakpoint;
                final hasError =
                    state.error != null ||
                    state.closed ||
                    state.mutation?.error != null ||
                    state.mutation?.refreshError != null;
                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wideViewport ? 840 : double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.busy) const LinearProgressIndicator(),
                        if (messages.isNotEmpty)
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * 0.2,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: hasError
                                      ? Theme.of(context)
                                            .colorScheme
                                            .errorContainer
                                      : tokens.muted,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: hasError
                                        ? tokens.destructive
                                        : tokens.border,
                                    width: tokens.borderWidth,
                                  ),
                                ),
                                child: SingleChildScrollView(
                                  child: SelectableText(
                                    messages.map(strings.message).join('\n'),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: constraints.maxHeight * 0.35,
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: ValueListenableBuilder<NotebookSyncState>(
                                valueListenable: _workspace.synchronization,
                                builder: (context, sync, _) => OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: tokens.muted,
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: state.closed
                                      ? null
                                      : () => showNotebookSyncPanel(
                                          context,
                                          _workspace.synchronization,
                                        ),
                                  icon: Icon(
                                    Icons.cloud_outlined,
                                    size: 18,
                                    color: tokens.accent,
                                  ),
                                  label: Text(notebookSyncStatus(context, sync)),
                                ),
                              ),
                            ),
                            if (!_showSearch) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.card,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: tokens.border,
                                    width: tokens.borderWidth,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    TextButton(
                                      onPressed: state.canBrowse
                                          ? () => _workspace.navigate(null)
                                          : null,
                                      child: Text(strings.text('Root')),
                                    ),
                                    IconButton(
                                      tooltip: strings.text('Up one folder'),
                                      onPressed:
                                          state.canBrowse &&
                                              directory?.parentId != null
                                          ? () => _workspace.navigate(
                                              directory!.parentId,
                                            )
                                          : null,
                                      icon: const Icon(Icons.arrow_upward),
                                    ),
                                    Expanded(
                                      child: SelectableText(
                                        directory == null
                                            ? strings.text('Managed notebook')
                                            : directory.path == '.'
                                            ? '/'
                                            : directory.path,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: tokens.mutedForeground,
                                            ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: strings.text('Refresh'),
                                      onPressed: state.canBrowse
                                          ? _workspace.refresh
                                          : null,
                                      icon: const Icon(Icons.refresh),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  FilledButton.icon(
                                    onPressed: state.canMutate
                                        ? () => _create(folder: false)
                                        : null,
                                    icon: const Icon(Icons.note_add_outlined),
                                    label: Text(strings.text('New note')),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: state.canMutate
                                        ? () => _create(folder: true)
                                        : null,
                                    icon: const Icon(
                                      Icons.create_new_folder_outlined,
                                    ),
                                    label: Text(strings.text('New folder')),
                                  ),
                                  PopupMenuButton<DocumentImportKind>(
                                    tooltip: strings.text(
                                      'Import files into this folder',
                                    ),
                                    enabled:
                                        state.canMutate &&
                                        !widget.transferReserved,
                                    onSelected: _importFiles,
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: DocumentImportKind.file,
                                        child: Text(
                                          strings.text('Import file'),
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: DocumentImportKind.zip,
                                        child: Text(
                                          strings.text('Import files ZIP'),
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: DocumentImportKind.folder,
                                        child: Text(
                                          strings.text('Import files folder'),
                                        ),
                                      ),
                                    ],
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                        minWidth: 48,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: tokens.controlBorder,
                                            width: tokens.borderWidth,
                                          ),
                                        ),
                                        child: Text(
                                          strings.text('Import files'),
                                        ),
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: state.closed
                                        ? null
                                        : widget.onShowInbox,
                                    icon: const Icon(
                                      Icons.move_to_inbox_outlined,
                                    ),
                                    label: Text(
                                      strings.text('Incoming shares'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _showSearch
                          ? _SearchPanel(
                              workspace: _workspace,
                              state: state,
                              onClose: _closeSearch,
                            )
                          : directory == null
                          ? Center(
                              child: Text(
                                state.busy
                                    ? strings.text('Opening managed notebook…')
                                    : strings.text(
                                        'The notebook could not open. Use Refresh to retry.',
                                      ),
                              ),
                            )
                          : directory.entries.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.folder_open_outlined,
                                      size: 48,
                                      color: tokens.mutedForeground,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      strings.text('This folder is empty.'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: tokens.mutedForeground,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                24,
                              ),
                              itemCount: directory.entries.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final entry = directory.entries[index];
                                final markers = <String>[
                                  if (!entry.exists)
                                    strings.text('Missing content'),
                                  if (entry.encrypted)
                                    strings.text('Encrypted'),
                                  if (entry.isFolder) strings.text('Folder'),
                                ];
                                final iconColor = !entry.exists
                                    ? tokens.destructive
                                    : entry.encrypted
                                    ? tokens.warning
                                    : entry.isFolder
                                    ? tokens.accent
                                    : tokens.mutedForeground;
                                final iconData = !entry.exists
                                    ? Icons.error_outline
                                    : entry.encrypted
                                    ? Icons.lock_outlined
                                    : entry.isFolder
                                    ? Icons.folder_outlined
                                    : Icons.description_outlined;
                                return Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: !entry.exists
                                          ? tokens.destructive
                                          : tokens.border,
                                      width: tokens.borderWidth,
                                    ),
                                  ),
                                  child: ListTile(
                                    key: ValueKey(entry.id),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    leading: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: iconColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(iconData, color: iconColor),
                                    ),
                                    title: Text(entry.name),
                                    subtitle: markers.isEmpty
                                        ? null
                                        : Text(
                                            markers.join(' · '),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: !entry.exists
                                                      ? tokens.destructive
                                                      : entry.encrypted
                                                      ? tokens.warning
                                                      : tokens.mutedForeground,
                                                ),
                                          ),
                                    onTap: !state.canMutate
                                        ? null
                                        : () {
                                            if (entry.isFolder) {
                                              unawaited(
                                                _workspace.navigate(entry.id),
                                              );
                                            } else {
                                              unawaited(
                                                _workspace.openNote(entry),
                                              );
                                            }
                                          },
                                    trailing: PopupMenuButton<String>(
                                      tooltip: strings.text(
                                        'Actions for {name}',
                                        {'name': entry.name},
                                      ),
                                      enabled: state.canMutate,
                                      onSelected: (action) =>
                                          _action(entry, action),
                                      itemBuilder: (context) => [
                                        if (!entry.isFolder)
                                          PopupMenuItem(
                                            value: 'tags',
                                            child: Text(strings.text('Tags')),
                                          ),
                                        PopupMenuItem(
                                          value: 'rename',
                                          child: Text(strings.text('Rename')),
                                        ),
                                        PopupMenuItem(
                                          value: 'move',
                                          child: Text(strings.text('Move')),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(strings.text('Delete')),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

class _SearchPanel extends StatefulWidget {
  const _SearchPanel({
    required this.workspace,
    required this.state,
    required this.onClose,
  });

  final NotebookWorkspace workspace;
  final NotebookWorkspaceState state;
  final VoidCallback onClose;

  @override
  State<_SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<_SearchPanel> {
  final _text = TextEditingController();
  CoreTags? _tags;
  String? _tag;
  String? _tagsError;
  bool _caseSensitive = false;
  bool _loadingTags = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_loadTags());
    });
  }

  Future<void> _loadTags() async {
    widget.workspace.clearSearch();
    setState(() {
      _loadingTags = true;
      _tagsError = null;
    });
    try {
      final tags = await widget.workspace.loadTags();
      if (!mounted) return;
      setState(() {
        _tags = tags;
        if (!tags.tags.any((tag) => tag.name == _tag)) _tag = null;
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _tags = null;
          _tag = null;
          _tagsError = NotebookWorkspace.describeError(error);
        });
      }
    } finally {
      if (mounted) setState(() => _loadingTags = false);
    }
  }

  void _submit() {
    if (!widget.state.canMutate || _loadingTags) return;
    FocusScope.of(context).unfocus();
    unawaited(
      widget.workspace.search(
        _text.text,
        tag: _tag,
        caseSensitive: _caseSensitive,
      ),
    );
  }

  void _clear() {
    _text.clear();
    setState(() {
      _tag = null;
      _caseSensitive = false;
    });
    widget.workspace.clearSearch();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final result = state.search;
    final editable = state.canMutate || state.searching;
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 1 + (result?.matches.length ?? 0),
      itemBuilder: (context, index) {
        if (index != 0) {
          final currentResult = result!;
          final hit = currentResult.matches[index - 1];
          return ListTile(
            key: ValueKey('search-${hit.id}'),
            leading: const Icon(Icons.description_outlined),
            title: Text(hit.path),
            subtitle: hit.line == 0
                ? Text(AppStrings.of(context).text('Matches selected tag'))
                : Text(AppStrings.of(context).text('Line {line}: {snippet}', {'line': (hit.line).toString(), 'snippet': (hit.snippet).toString()})),
            onTap: state.canMutate
                ? () => widget.workspace.openSearchHit(currentResult, hit)
                : null,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.of(context).text('Search saved Markdown and text notes throughout this notebook. Unsaved editor changes are not searched.'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              enabled: editable,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(labelText: AppStrings.of(context).text('Search text')),
              onChanged: (_) => widget.workspace.clearSearch(),
              onSubmitted: (_) => _submit(),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(AppStrings.of(context).text('Case sensitive')),
              value: _caseSensitive,
              onChanged: editable
                  ? (value) {
                      setState(() => _caseSensitive = value!);
                      widget.workspace.clearSearch();
                    }
                  : null,
            ),
            InputDecorator(
              decoration: InputDecoration(labelText: AppStrings.of(context).text('Filter by tag')),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _tag ?? '',
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: '', child: Text(AppStrings.of(context).text('Any tag'))),
                    for (final tag in _tags?.tags ?? <CoreTag>[])
                      DropdownMenuItem(
                        value: tag.name,
                        child: Text(
                          _tagLabel(context, tag),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: editable && !_loadingTags && _tagsError == null
                      ? (value) {
                          setState(() => _tag = value == '' ? null : value);
                          widget.workspace.clearSearch();
                        }
                      : null,
                ),
              ),
            ),
            if (_loadingTags) Text(AppStrings.of(context).text('Loading tag filters…')),
            if (_tagsError != null) ...[
              SelectableText(AppStrings.of(context).text('Tag filters could not load: {_tagsError}', {'_tagsError': (AppStrings.of(context).message(_tagsError)).toString()})),
              TextButton(
                onPressed: state.canMutate ? _loadTags : null,
                child: Text(AppStrings.of(context).text('Retry tag filters')),
              ),
            ],
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: state.canMutate && !_loadingTags ? _submit : null,
                  icon: const Icon(Icons.search),
                  label: Text(AppStrings.of(context).text('Search')),
                ),
                if (state.searching)
                  TextButton(
                    onPressed: state.searchCancelled
                        ? null
                        : widget.workspace.cancelSearch,
                    child: Text(AppStrings.of(context).text('Cancel search')),
                  ),
                TextButton(
                  onPressed: _clear,
                  child: Text(AppStrings.of(context).text('Clear search')),
                ),
                TextButton(
                  onPressed: widget.onClose,
                  child: Text(AppStrings.of(context).text('Back to folders')),
                ),
              ],
            ),
            if (state.searching)
              Text(
                state.searchCancelled
                    ? AppStrings.of(context).text('Cancelling search…')
                    : AppStrings.of(context).text('Searching saved notes…'),
              )
            else if (state.searchCancelled)
              Text(AppStrings.of(context).text('Search cancelled.')),
            if (state.searchError != null)
              SelectableText(AppStrings.of(context).text('Search failed: {searchError}', {'searchError': (AppStrings.of(context).message(state.searchError)).toString()})),
            if (result != null) ...[
              Text(
                result.matches.isEmpty
                    ? AppStrings.of(context).text('No matching notes.')
                    : AppStrings.of(context).text('{length} matching notes.', {'length': (result.matches.length).toString()}),
              ),
              if (result.limited)
                Text(
                  AppStrings.of(context).text('Results are incomplete: the search limit was reached. Narrow your search.'),
                ),
              if (result.skipped != 0)
                Text(
                  AppStrings.of(context).text('{skipped} unsupported or unavailable notes were skipped.', {'skipped': (result.skipped).toString()}),
                ),
            ],
          ],
        );
      },
    );
  }
}

String _tagLabel(BuildContext context, CoreTag tag) =>
    tag.parent.isEmpty ? tag.name : AppStrings.of(context).text('{name} (parent: {parent})', {'name': (tag.name).toString(), 'parent': (tag.parent).toString()});

class _TagDialog extends StatefulWidget {
  const _TagDialog({required this.workspace, required this.entry});

  final NotebookWorkspace workspace;
  final CoreEntry entry;

  @override
  State<_TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends State<_TagDialog> {
  CoreTags? _tags;
  Set<String> _selected = {};
  bool _busy = true;
  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _tags = null;
      _error = null;
      _message = null;
    });
    try {
      final tags = await widget.workspace.loadTags(widget.entry);
      if (!mounted) return;
      setState(() {
        _tags = tags;
        _selected = tags.assigned.toSet();
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = NotebookWorkspace.describeError(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final snapshot = _tags;
    if (snapshot == null || _busy || _error != null) return;
    final name = await showDialog<String>(
      context: context,
      builder: (context) =>
          _NameDialog(title: AppStrings.of(context).text('New tag'), initial: '', note: false),
    );
    if (name == null || !mounted) return;
    await _write(createName: name);
  }

  Future<void> _write({String? createName}) async {
    final snapshot = _tags;
    if (snapshot == null || _busy || _error != null) return;
    final selection = _selected.toSet();
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final result = createName == null
          ? await widget.workspace.setTags(
              widget.entry,
              snapshot,
              selection.toList(),
            )
          : await widget.workspace.createTag(
              widget.entry,
              snapshot,
              createName,
            );
      if (!mounted) return;
      if (result == null) {
        setState(() {
          _tags = null;
          _error = 'The tag snapshot is no longer current. Reload tags before saving.';
        });
        return;
      }
      if (createName == null && result.applied && result.refreshError == null) {
        Navigator.pop(context, true);
        return;
      }
      setState(() {
        _tags = result.tags;
        if (result.tags != null) {
          _selected = createName == null
              ? result.tags!.assigned.toSet()
              : selection;
          if (createName != null && result.applied) _selected.add(createName);
        }
        _message = result.applied
            ? result.refreshError == null
                  ? 'Tag created. Select assignments and Save to apply them to this note.'
                  : '${createName == null ? 'Tags saved' : 'Tag created'}, but tags could not be refreshed. The change was not rolled back.'
            : null;
        final errors = [
          if (result.error != null) AppStrings.of(context).text('Change failed: {error}', {'error': (AppStrings.of(context).message(result.error)).toString()}),
          if (result.refreshError != null)
            AppStrings.of(context).text('Refresh failed: {refreshError}', {'refreshError': (AppStrings.of(context).message(result.refreshError)).toString()}),
        ];
        _error = errors.isEmpty ? null : errors.join('\n');
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _tags = null;
          _error = NotebookWorkspace.describeError(error);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<NotebookWorkspaceState>(
    valueListenable: widget.workspace,
    builder: (context, state, _) {
      final tags = _tags;
      final definitions = {
        for (final tag in tags?.tags ?? <CoreTag>[]) tag.name: tag,
      };
      final names = {
        ...definitions.keys,
        ...?tags?.assigned,
        ..._selected,
      }.toList()..sort();
      final canSave =
          !_busy && tags != null && _error == null && state.canMutate;
      return PopScope<Object?>(
        canPop: !_busy,
        child: AlertDialog(scrollable: true, 
          title: Text(AppStrings.of(context).text('Tags for “{name}”', {'name': (widget.entry.name).toString()})),
          content: SizedBox(
            width: 420,
            height: 360,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_busy) const LinearProgressIndicator(),
                if (_message != null || _error != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 140),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        [_message, _error].whereType<String>().map(AppStrings.of(context).message).join('\n'),
                      ),
                    ),
                  ),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: canSave ? _create : null,
                      child: Text(AppStrings.of(context).text('Create tag')),
                    ),
                    TextButton(
                      onPressed: !_busy && state.canMutate ? _load : null,
                      child: Text(AppStrings.of(context).text('Reload tags')),
                    ),
                  ],
                ),
                Expanded(
                  child: tags == null
                      ? Text(
                          _busy
                              ? AppStrings.of(context).text('Loading tags…')
                              : AppStrings.of(context).text('Complete tag data is required before saving.'),
                        )
                      : names.isEmpty
                      ? Text(AppStrings.of(context).text('No tags yet. Create a tag to get started.'))
                      : ListView.builder(
                          itemCount: names.length,
                          itemBuilder: (context, index) {
                            final name = names[index];
                            final definition = definitions[name];
                            return CheckboxListTile(
                              title: Text(name),
                              subtitle: definition == null
                                  ? Text(
                                      AppStrings.of(context).text('Existing assignment without a definition; kept unless unchecked.'),
                                    )
                                  : definition.parent.isNotEmpty
                                  ? Text(AppStrings.of(context).text('Parent: {parent}', {'parent': (definition.parent).toString()}))
                                  : null,
                              value: _selected.contains(name),
                              onChanged: canSave
                                  ? (selected) {
                                      setState(() {
                                        if (selected!) {
                                          _selected.add(name);
                                        } else {
                                          _selected.remove(name);
                                        }
                                      });
                                    }
                                  : null,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: Text(AppStrings.of(context).text('Cancel')),
            ),
            FilledButton(
              onPressed: canSave ? () => _write() : null,
              child: Text(AppStrings.of(context).text('Save')),
            ),
          ],
        ),
      );
    },
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.initial,
    required this.note,
    this.notebook = false,
    this.detail,
  });

  final String title;
  final String initial;
  final bool note;
  final bool notebook;
  final String? detail;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _form = GlobalKey<FormState>();

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _controller.text);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(scrollable: true, 
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.detail != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(widget.detail!),
            ),
          Form(
            key: _form,
            child: TextFormField(
              controller: _controller,
              autofocus: true,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: AppStrings.of(context).text('Name'),
                helperMaxLines: widget.notebook ? 3 : null,
                helperText: widget.note
                    ? AppStrings.of(context).text('Include .md (Markdown) or .txt (plain text).')
                    : widget.notebook
                    ? AppStrings.of(context).text('Display name only. The notebook folder is not renamed.')
                    : null,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? AppStrings.of(context).text('Enter a name.')
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(AppStrings.of(context).text('Cancel')),
      ),
      FilledButton(onPressed: _submit, child: Text(AppStrings.of(context).text('Save'))),
    ],
  );
}

String _childPath(String parent, String name) =>
    parent == '.' ? name : '$parent/$name';

class _FolderPicker extends StatefulWidget {
  const _FolderPicker({
    required this.workspace,
    required this.source,
    required this.sourcePath,
  });

  final NotebookWorkspace workspace;
  final CoreEntry source;
  final String sourcePath;

  @override
  State<_FolderPicker> createState() => _FolderPickerState();
}

class _FolderPickerState extends State<_FolderPicker> {
  CoreDirectory? _directory;
  bool _loading = true;
  String? _error;
  String? _requestedFolder;

  bool _excluded(String path) =>
      widget.source.isFolder &&
      (path == widget.sourcePath || path.startsWith('${widget.sourcePath}/'));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load(null));
    });
  }

  Future<void> _load(String? folderId) async {
    setState(() {
      _loading = true;
      _error = null;
      _requestedFolder = folderId;
    });
    try {
      final directory = await widget.workspace.listDestination(folderId);
      if (!mounted) return;
      setState(() => _directory = directory);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = NotebookWorkspace.describeError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final directory = _directory;
    final folders =
        directory?.entries.where((entry) => entry.isFolder).toList() ??
        <CoreEntry>[];
    return AlertDialog(scrollable: true, 
      title: Text(AppStrings.of(context).text('Move “{name}”', {'name': (widget.source.name).toString()})),
      content: SizedBox(
        width: 420,
        height: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_loading) const LinearProgressIndicator(),
            Text(
              directory == null || directory.path == '.' ? '/' : directory.path,
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: _loading ? null : () => _load(null),
                  child: Text(AppStrings.of(context).text('Root')),
                ),
                TextButton(
                  onPressed: !_loading && directory?.parentId != null
                      ? () => _load(directory!.parentId)
                      : null,
                  child: Text(AppStrings.of(context).text('Up')),
                ),
                TextButton(
                  onPressed: _loading ? null : () => _load(_requestedFolder),
                  child: Text(AppStrings.of(context).text('Refresh')),
                ),
              ],
            ),
            if (_error != null)
              Flexible(
                child: SingleChildScrollView(child: SelectableText(AppStrings.of(context).message(_error!))),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: folders.length,
                itemBuilder: (context, index) {
                  final entry = folders[index];
                  final excluded = _excluded(
                    _childPath(directory!.path, entry.name),
                  );
                  return ListTile(
                    key: ValueKey(entry.id),
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(entry.name),
                    subtitle: Text(
                      excluded
                          ? AppStrings.of(context).text('Cannot move into this folder or its descendants')
                          : !entry.exists
                          ? AppStrings.of(context).text('Missing content')
                          : AppStrings.of(context).text('Folder'),
                    ),
                    onTap: _loading || _error != null || excluded
                        ? null
                        : () => _load(entry.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: Text(AppStrings.of(context).text('Cancel')),
        ),
        FilledButton(
          onPressed:
              !_loading &&
                  _error == null &&
                  directory != null &&
                  !_excluded(directory.path)
              ? () => Navigator.pop(context, directory.folderId)
              : null,
          child: Text(AppStrings.of(context).text('Move here')),
        ),
      ],
    );
  }
}
