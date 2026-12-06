import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../state/register_controller.dart';
import '../theme/register_theme.dart';
import 'home_screen.dart';

/// Single startup loading screen that runs real initialization in the background
/// while displaying a random Register-themed loading line with animated dots.
class LoadingStartupScreen extends StatefulWidget {
  const LoadingStartupScreen({super.key, required this.controller});
  final RegisterController controller;

  @override
  State<LoadingStartupScreen> createState() => _LoadingStartupScreenState();
}

class _LoadingStartupScreenState extends State<LoadingStartupScreen> {
  static const List<String> _loadingLines = [
    'Gathering Pencils',
    'Erasing Random Doodles',
    'Sharpening Ledgers',
    'Straightening Paper Edges',
    'Counting Loose Coins',
    'Checking Ink Levels',
    'Flipping to Today\'s Page',
  ];

  late final String _line;
  Timer? _dotTimer;
  int _dotCount = 1;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _line = _loadingLines[Random().nextInt(_loadingLines.length)];
    _dotTimer = Timer.periodic(const Duration(milliseconds: 360), (_) {
      if (!mounted) return;
      setState(() => _dotCount = (_dotCount % 3) + 1);
    });
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 950));
    await Future.wait([
      NotificationService.instance.init(),
      widget.controller.init(),
      minDelay,
    ]);
    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _dotTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rc = Theme.of(context).extension<RegisterColors>()!;
    if (_ready) {
      return HomeScreen(controller: widget.controller);
    }

    final dots = '.' * _dotCount;

    return Scaffold(
      backgroundColor: rc.paperBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Image.asset(
                'assets/icon/icon_full.png',
                width: 96,
                height: 96,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: 260,
              child: Text(
                '$_line$dots',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: rc.inkSecondary,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
