import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';
import 'state/kinetic_controller.dart';
import 'theme/brutal_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: BrutalColors.bgPitch,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: BrutalColors.bgPitch,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final controller = KineticController();
  await controller.init();

  runApp(KineticApp(controller: controller));
}

class KineticApp extends StatelessWidget {
  final KineticController controller;

  const KineticApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KINETIC',
      debugShowCheckedModeBanner: false,
      theme: BrutalTheme.build(),
      home: KineticSplashScreen(controller: controller),
    );
  }
}
