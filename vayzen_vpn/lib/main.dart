import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/vpn_provider.dart';
import 'screens/splash_screen.dart';
import 'theme/vayzen_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: VayzenTheme.bgDeep,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }
  runApp(const VayzenApp());
}

class VayzenApp extends StatelessWidget {
  const VayzenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<VpnProvider>(
      create: (_) => VpnProvider(),
      child: MaterialApp(
        title: 'VAYZEN VPN',
        debugShowCheckedModeBanner: false,
        theme: VayzenTheme.darkTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
