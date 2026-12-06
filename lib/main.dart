import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/database_helper.dart';
import 'data/safebunk_repository.dart';
import 'providers/safebunk_store.dart';
import 'providers/theme_provider.dart';
import 'screens/main_shell.dart';
import 'services/cloud_sync_service.dart';
import 'services/notification_service.dart';
import 'theme/safebunk_theme.dart';
import 'widgets/cold_start_splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dbHelper = DatabaseHelper();
  final repository = SafeBunkRepository(dbHelper);
  final notificationService = NotificationService();
  final cloudSyncService = CloudSyncService(repository);

  final themeProvider = ThemeProvider();
  await themeProvider.loadSavedTheme();

  final store = SafeBunkStore(
    repository: repository,
    notificationService: notificationService,
    cloudSyncService: cloudSyncService,
  );
  await store.initialize();

  // Sync theme with persisted AppSettings if set
  if (store.appSettings.themeId != themeProvider.themeId) {
    await themeProvider.setTheme(store.appSettings.themeId);
  }

  runApp(
    SafeBunkApp(
      themeProvider: themeProvider,
      store: store,
    ),
  );
}

class SafeBunkApp extends StatelessWidget {
  final ThemeProvider themeProvider;
  final SafeBunkStore store;

  const SafeBunkApp({
    super.key,
    required this.themeProvider,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: store),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, tp, _) {
          final lightTheme = SafeBunkThemes.buildTheme(
            tp.themeId,
            platformBrightness: Brightness.light,
          );
          final darkTheme = SafeBunkThemes.buildTheme(
            tp.themeId,
            platformBrightness: Brightness.dark,
          );
          return MaterialApp(
            title: 'SafeBunk',
            debugShowCheckedModeBanner: false,
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: ThemeMode.system,
            home: const ColdStartSplashGate(
              child: MainShell(),
            ),
          );
        },
      ),
    );
  }
}
