import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'i18n/app_strings.dart';
import 'models/ai_service.dart';
import 'screens/home_screen.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Matte Obsidian Dark edge-to-edge system chrome.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: AppColors.border,
    ),
  );

  final storage = await StorageService.create();
  final initialLanguage = storage.loadLanguage();
  final initialAutoSend = storage.loadAutoSend();
  final initialDesktopMode = storage.loadDesktopMode();
  final initialLastPrompt = storage.loadLastPrompt();
  final initialHistory = storage.loadHistory();

  runApp(
    AjayDXApp(
      storage: storage,
      initialLanguage: initialLanguage,
      initialAutoSend: initialAutoSend,
      initialDesktopMode: initialDesktopMode,
      initialLastPrompt: initialLastPrompt,
      initialHistory: initialHistory,
    ),
  );
}

class AjayDXApp extends StatelessWidget {
  const AjayDXApp({
    super.key,
    required this.storage,
    required this.initialLanguage,
    required this.initialAutoSend,
    required this.initialDesktopMode,
    required this.initialLastPrompt,
    required this.initialHistory,
  });

  final StorageService storage;
  final AppLanguage initialLanguage;
  final bool initialAutoSend;
  final bool initialDesktopMode;
  final String initialLastPrompt;
  final List<PromptHistoryItem> initialHistory;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AjayDX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: HomeScreen(
        storage: storage,
        initialLanguage: initialLanguage,
        initialAutoSend: initialAutoSend,
        initialDesktopMode: initialDesktopMode,
        initialLastPrompt: initialLastPrompt,
        initialHistory: initialHistory,
      ),
    );
  }
}
