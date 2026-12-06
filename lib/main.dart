import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'state/register_controller.dart';
import 'theme/register_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = RegisterController();
  runApp(RegisterApp(controller: controller));
}

class RegisterApp extends StatelessWidget {
  const RegisterApp({super.key, required this.controller});
  final RegisterController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final platformBrightness = MediaQuery.platformBrightnessOf(context);
        return MaterialApp(
          title: 'Register',
          debugShowCheckedModeBanner: false,
          theme: buildRegisterThemeForId(
            controller.themeId,
            platformBrightness,
          ),
          home: LoadingStartupScreen(controller: controller),
        );
      },
    );
  }
}
