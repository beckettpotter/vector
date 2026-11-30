import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(VectorApp(services: await Services.create()));
}

class VectorApp extends StatelessWidget {
  final Services services;
  const VectorApp({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    // Rebuilt when the theme setting changes, so the whole app switches at once.
    return ListenableBuilder(
      listenable: services.settings,
      builder: (context, _) => MaterialApp(
        title: 'Vector',
        debugShowCheckedModeBanner: false,
        theme: buildVectorTheme(services.themes.byId(services.settings.themeId)),
        themeAnimationDuration: Duration.zero,
        home: HomeScreen(services: services),
      ),
    );
  }
}
