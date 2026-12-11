import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'app/dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const config = AppConfig.fromEnvironment();
  if (!config.isValid) {
    debugPrint(
      'Empty config keys: ${config.missingKeys.join(', ')}. '
      'Remove them from config.json to use the defaults.',
    );
  }

  final providers = await buildProviders(config);
  runApp(MultiProvider(providers: providers, child: const App()));
}
