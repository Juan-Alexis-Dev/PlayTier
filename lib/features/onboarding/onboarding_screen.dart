import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme/preset_palettes.dart';
import '../../domain/models/api_kind.dart';
import '../../domain/models/home_playlists_option.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/cover_image.dart';
import '../api_keys/api_key_form.dart';
import '../api_keys/api_key_info.dart';
import 'onboarding_view_model.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/skeleton.dart';
import '../../domain/models/main_playlist.dart';
import '../../shared/widgets/liked_songs_cover.dart';

/// API keys (one screen per API) → login → main playlist → Home playlists
/// option → palette (FR-1).
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final theme = Theme.of(context);
    final error = vm.errorMessage;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.onboardingStep(
                      vm.step.index + 1,
                      OnboardingStep.values.length,
                    ),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: switch (vm.step) {
                      OnboardingStep.spotifyApi ||
                      OnboardingStep.listenBrainzApi => _ApiStep(vm),
                      OnboardingStep.login => _LoginStep(vm),
                      OnboardingStep.mainPlaylist => _MainPlaylistStep(vm),
                      OnboardingStep.homePlaylists => _HomePlaylistsStep(vm),
                      OnboardingStep.palette => _PaletteStep(vm),
                    },
                  ),
                  // API steps show the error under their field.
                  if (error != null && vm.step.api == null) ...[
                    const SizedBox(height: 8),
                    Text(
                      error,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  if (vm.step.index > OnboardingStep.login.index) ...[
                    const SizedBox(height: 16),
                    _NavigationButtons(vm),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(subtitle, style: textTheme.bodyMedium),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _LoginStep extends StatelessWidget {
  const _LoginStep(this.vm);

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    // Scrolls with large system font sizes instead of overflowing.
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 96),
            const SizedBox(height: 16),
            Text(l10n.onboardingWelcome, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              vm.returning
                  ? l10n.onboardingLoggedOut
                  : l10n.onboardingLoginPrompt,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: vm.busy ? null : vm.login,
              icon: const Icon(Icons.login),
              label: Text(l10n.onboardingLogin),
            ),
            if (vm.busy) ...[
              const SizedBox(height: 16),
              Text(l10n.onboardingFinishInBrowser),
            ] else ...[
              const SizedBox(height: 8),
              // E.g. the login failed because of a wrong Client ID.
              TextButton.icon(
                onPressed: vm.editApiKeys,
                icon: const Icon(Icons.key),
                label: Text(l10n.onboardingChangeKeys),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One screen per API (first launch): what it is for, where to get it,
/// what to do, and the field. Optional APIs can be skipped.
class _ApiStep extends StatelessWidget {
  const _ApiStep(this.vm);

  final OnboardingViewModel vm;

  Future<void> _skip(BuildContext context, ApiKind kind) async {
    final info = ApiKeyInfo.of(kind);
    final l10n = context.l10n;
    final skip = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.info_outline),
        title: Text(l10n.onboardingContinueWithout(info.title)),
        content: Text(info.missingWarning ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.onboardingAddNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commonSkip),
          ),
        ],
      ),
    );
    if (skip == true) vm.skipApiKey();
  }

  @override
  Widget build(BuildContext context) {
    final kind = vm.step.api!;
    final theme = Theme.of(context);
    final count = ApiKind.values.length;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kind == ApiKind.spotify && !vm.returning) ...[
          Row(
            children: [
              const AppLogo(size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.onboardingWelcome,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Text(
          l10n.onboardingApiIntro(kind.index + 1, count),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ApiKeyForm(
            // A new form (and text field) for each API.
            key: ValueKey(kind),
            kind: kind,
            initialValue: vm.apiKeyValue(kind),
            busy: vm.busy,
            error: vm.errorMessage,
            saveLabel: l10n.onboardingSaveAndContinue,
            onSave: vm.saveApiKey,
            actions: [
              if (kind != ApiKind.spotify)
                TextButton(
                  onPressed: vm.busy ? null : vm.editApiKeys,
                  child: Text(l10n.commonBack),
                ),
              if (!kind.isRequired)
                OutlinedButton(
                  onPressed: vm.busy ? null : () => _skip(context, kind),
                  child: Text(l10n.commonSkip),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MainPlaylistStep extends StatelessWidget {
  const _MainPlaylistStep(this.vm);

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) {
    final playlists = vm.playlistOptions;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepHeader(l10n.onboardingMainTitle, l10n.onboardingMainSubtitle),
        Expanded(
          child: vm.busy && playlists.isEmpty
              ? const SingleChildScrollView(
                  physics: NeverScrollableScrollPhysics(),
                  child: SkeletonTrackList(),
                )
              : ListView.builder(
                  // Liked Songs first, then the user's playlists (FR-16.1);
                  // Retry when they could not be loaded.
                  itemCount: playlists.length + (playlists.isEmpty ? 2 : 1),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final selected = MainPlaylist.isLikedSongs(
                        vm.mainPlaylistId,
                      );
                      return ListTile(
                        leading: const LikedSongsCover(),
                        title: Text(l10n.likedSongs),
                        subtitle: Text(l10n.likedSongsSubtitle),
                        selected: selected,
                        trailing: selected
                            ? const Icon(Icons.check_circle)
                            : null,
                        onTap: () =>
                            vm.selectMainPlaylist(MainPlaylist.likedSongsId),
                      );
                    }
                    if (playlists.isEmpty) {
                      return Center(
                        child: OutlinedButton.icon(
                          onPressed: vm.loadPlaylists,
                          icon: const Icon(Icons.refresh),
                          label: Text(l10n.commonRetry),
                        ),
                      );
                    }
                    final playlist = playlists[index - 1];
                    final selected = playlist.id == vm.mainPlaylistId;
                    return ListTile(
                      leading: _Cover(playlist.coverUrl),
                      title: Text(playlist.name),
                      subtitle: Text(l10n.trackCount(playlist.trackCount)),
                      selected: selected,
                      trailing: selected
                          ? const Icon(Icons.check_circle)
                          : null,
                      onTap: () => vm.selectMainPlaylist(playlist.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(this.url);

  final String? url;

  @override
  Widget build(BuildContext context) => CoverImage(url);
}

class _HomePlaylistsStep extends StatelessWidget {
  const _HomePlaylistsStep(this.vm);

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget option(HomePlaylistsOption value, String title, String subtitle) {
      final selected = vm.homePlaylistsOption == value;
      return ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        selected: selected,
        trailing: selected
            ? const Icon(Icons.check_circle)
            : const Icon(Icons.circle_outlined),
        onTap: () => vm.selectHomePlaylistsOption(value),
      );
    }

    final l10n = context.l10n;
    return ListView(
      children: [
        _StepHeader(l10n.onboardingHomeTitle, l10n.onboardingHomeSubtitle),
        option(
          HomePlaylistsOption.appOnly,
          l10n.onboardingHomeAppOnly,
          l10n.onboardingHomeAppOnlySubtitle,
        ),
        option(
          HomePlaylistsOption.includeSpotify,
          l10n.onboardingHomeAll,
          l10n.onboardingHomeAllSubtitle,
        ),
      ],
    );
  }
}

class _PaletteStep extends StatelessWidget {
  const _PaletteStep(this.vm);

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      children: [
        _StepHeader(
          context.l10n.onboardingPaletteTitle,
          context.l10n.onboardingPaletteSubtitle,
        ),
        Wrap(
          spacing: 20,
          runSpacing: 16,
          children: [
            for (final palette in PresetPalettes.all)
              // The selected palette is only shown by a ring: tell screen
              // readers too.
              Semantics(
                selected: palette == vm.palette,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => vm.selectPalette(palette),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Color(palette.seed),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette == vm.palette
                                  ? colorScheme.onSurface
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(palette.name),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _NavigationButtons extends StatelessWidget {
  const _NavigationButtons(this.vm);

  final OnboardingViewModel vm;

  @override
  Widget build(BuildContext context) {
    final isLast = vm.step == OnboardingStep.palette;
    return Row(
      children: [
        if (vm.canGoBack)
          TextButton(
            onPressed: vm.busy ? null : vm.back,
            child: Text(context.l10n.commonBack),
          ),
        const Spacer(),
        FilledButton(
          onPressed: vm.canGoNext && !vm.busy ? vm.next : null,
          child: Text(
            isLast ? context.l10n.onboardingFinish : context.l10n.commonNext,
          ),
        ),
      ],
    );
  }
}
