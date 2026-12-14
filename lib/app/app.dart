import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth_repository.dart';
import '../features/settings/settings_view_model.dart';
import '../l10n/l10n.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import '../l10n/app_text.dart';
import '../domain/models/app_theme_mode.dart';
import '../data/repositories/level_widget_repository.dart';
import '../data/services/widget/level_widget_service.dart';
import '../features/settings/app_background_view_model.dart';
import '../shared/widgets/app_background.dart';

/// Root widget. Expects the providers from `dependencies.dart` above it.
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  // Created once so rebuilds (e.g. palette changes) keep navigation state.
  late final GoRouter _router = createRouter(
    auth: context.read<AuthRepository>(),
    settings: context.read<SettingsViewModel>(),
  );

  StreamSubscription<void>? _widgetTaps;

  @override
  void initState() {
    super.initState();
    // A tap on the home screen widget opens Now Playing (FR-21.1).
    final service = context.read<LevelWidgetService?>();
    if (service == null || !service.isSupported) return;
    _widgetTaps = service.opened.listen((_) => _openNowPlaying());
    unawaited(
      service.launchedFromWidget().then((fromWidget) {
        if (fromWidget) _openNowPlaying();
      }),
    );
  }

  void _openNowPlaying() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_router.push(AppRoutes.nowPlaying));
    });
  }

  @override
  void dispose() {
    unawaited(_widgetTaps?.cancel());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();
    final languageCode = settings.language.code;

    return MaterialApp.router(
      title: 'PlayTier',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(settings.palette),
      darkTheme: AppTheme.dark(settings.palette),
      themeMode: switch (settings.themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      // Null follows the device; a language it does not have is English
      // (the first supported locale).
      locale: languageCode == null ? null : Locale(languageCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      // ViewModels and helpers have no context: give them the texts of
      // the language on screen (FR-20.2).
      builder: (context, child) {
        AppText.use(context.l10n);
        _paintWidget(context);
        final page = child ?? const SizedBox.shrink();
        // Image chosen in Settings, behind every screen.
        final background = context.watch<AppBackgroundViewModel?>()?.image;
        return background == null
            ? page
            : AppBackground(image: background, child: page);
      },
      routerConfig: _router,
    );
  }

  /// The home screen widget uses the palette and mode on screen (FR-21.1).
  /// It only writes when the colors changed.
  void _paintWidget(BuildContext context) {
    final repository = context.read<LevelWidgetRepository?>();
    if (repository == null) return;
    final colors = Theme.of(context).colorScheme;
    // The same gradient and text color as Home's "Now playing" card.
    final value = (
      gradientStart: colors.primaryContainer.toARGB32(),
      gradientEnd: colors.tertiaryContainer.toARGB32(),
      starOn: colors.primary.toARGB32(),
      starOff: colors.onPrimaryContainer.withValues(alpha: 0.3).toARGB32(),
      text: colors.onPrimaryContainer.toARGB32(),
    );
    // After the frame: no work for the platform channel during build.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => repository.setColors(value),
    );
  }
}
