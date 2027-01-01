// SPDX-License-Identifier: LGPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_strings.dart';
import '../../services/preview_session.dart';
import '../../services/web_surface_platform.dart';

class NotebookPreview extends StatelessWidget {
  const NotebookPreview({
    required this.session,
    super.key,
  });

  final PreviewSession session;

  Widget _view(BuildContext context) => switch (defaultTargetPlatform) {
    TargetPlatform.android => AndroidView(
      key: ValueKey(session.surfaceId),
      viewType: WebSurfacePlatform.previewViewType,
      creationParams: {'surfaceId': session.surfaceId},
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: (_) => session.attachView(),
    ),
    TargetPlatform.iOS => UiKitView(
      key: ValueKey(session.surfaceId),
      viewType: WebSurfacePlatform.previewViewType,
      creationParams: {'surfaceId': session.surfaceId},
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: (_) => session.attachView(),
    ),
    _ => Center(
      child: Text(
        AppStrings.of(context).text(
          'A supported native preview surface is required. Source remains available.',
        ),
      ),
    ),
  };

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<PreviewSessionState>(
        valueListenable: session,
        builder: (context, state, _) => LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.busy)
                LinearProgressIndicator(
                  semanticsLabel: AppStrings.of(
                    context,
                  ).text('Preparing safe preview'),
                ),
              if (state.error != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.35,
                  ),
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          AppStrings.of(context).message(state.error!),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Semantics(
                  label: AppStrings.of(context).text(
                    'Read-only Markdown preview',
                  ),
                  child: _view(context),
                ),
              ),
            ],
          ),
        ),
      );
}
