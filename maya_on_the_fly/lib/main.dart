import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'core/theme_notifier.dart';
import 'features/settings/data/database/app_database.dart';
import 'utils/secure_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.initialize();
  await AppSecureStorage.migrateKeys();
  await ThemeNotifier.instance.load();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const MayaOnTheFlyApp());
}

class MayaOnTheFlyApp extends StatefulWidget {
  const MayaOnTheFlyApp({super.key});

  @override
  State<MayaOnTheFlyApp> createState() => _MayaOnTheFlyAppState();
}

class _MayaOnTheFlyAppState extends State<MayaOnTheFlyApp> {
  @override
  void initState() {
    super.initState();
    ThemeNotifier.instance.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeNotifier.instance.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Maya on the Fly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeNotifier.instance.themeMode,
      routerConfig: appRouter,
    );
  }
}
