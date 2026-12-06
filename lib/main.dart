import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'state/register_controller.dart';
import 'theme/register_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = RegisterController();
  runApp(RegisterApp(controller: controller));
}

class RegisterApp extends StatefulWidget {
  const RegisterApp({super.key, required this.controller});
  final RegisterController controller;

  @override
  State<RegisterApp> createState() => _RegisterAppState();
}

class _RegisterAppState extends State<RegisterApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      widget.controller.flushPendingIconSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final platformBrightness = MediaQuery.platformBrightnessOf(context);
        return MaterialApp(
          title: 'Register',
          debugShowCheckedModeBanner: false,
          theme: buildRegisterThemeForId(
            widget.controller.themeId,
            platformBrightness,
          ),
          home: LoadingStartupScreen(controller: widget.controller),
        );
      },
    );
  }
}
