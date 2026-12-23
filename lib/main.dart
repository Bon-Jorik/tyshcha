import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'state/game_controller.dart';
import 'storage/game_storage.dart';
import 'theme/app_theme.dart';
import 'ui/screens/start_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final controller = GameController(storage: JsonFileGameStorage());
  await controller.init();
  runApp(TyshchaApp(controller: controller));
}

class TyshchaApp extends StatelessWidget {
  const TyshchaApp({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Тыща!',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: StartScreen(controller: controller),
        );
      },
    );
  }
}
