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

  @override
  void dispose() {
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
        return child ?? const SizedBox.shrink();
      },
      routerConfig: _router,
    );
  }
}
