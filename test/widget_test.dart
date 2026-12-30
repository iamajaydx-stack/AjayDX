import 'package:ajaydx/i18n/app_strings.dart';
import 'package:ajaydx/models/ai_service.dart';
import 'package:ajaydx/services/js_injector.dart';
import 'package:ajaydx/services/storage_service.dart';
import 'package:ajaydx/theme/app_theme.dart';
import 'package:ajaydx/widgets/ai_tab_bar.dart';
import 'package:ajaydx/widgets/history_drawer.dart';
import 'package:ajaydx/widgets/neon_wordmark.dart';
import 'package:ajaydx/widgets/quick_action_bar.dart';
import 'package:ajaydx/widgets/unified_composer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AI services & localization', () {
    test('defines all 6 official AI URLs in exact order', () {
      expect(kAiServices.length, 6);
      expect(kAiServices.map((e) => e.url).toList(), <String>[
        'https://chatgpt.com',
        'https://gemini.google.com',
        'https://claude.ai',
        'https://www.perplexity.ai',
        'https://chat.deepseek.com',
        'https://grok.com',
      ]);
    });

    test('EN and HI strings map speech locales and status labels', () {
      expect(AppLanguage.en.speechLocale, 'en_IN');
      expect(AppLanguage.hi.speechLocale, 'hi_IN');
      expect(AppStrings.en.statusLabel(AiDispatchStatus.queued), 'Queued');
      expect(AppStrings.hi.statusLabel(AiDispatchStatus.queued), 'कतार में');
      expect(AppStrings.en.statusLabel(AiDispatchStatus.copied), 'Copied - Paste');
    });
  });

  group('JsInjector', () {
    test('safely JSON-escapes Hindi, quotes, newlines, and symbols', () {
      final script = JsInjector.buildFillScript(
        'नमस्ते "AI"\nline 2 \'test\' \$100',
      );
      expect(script, contains(r'\"AI\"'));
      expect(script, contains(r'\n'));
      expect(script, contains('नमस्ते'));
      expect(script, contains('#prompt-textarea'));
      expect(script, contains('div.ql-editor'));
    });

    test('parses single-encoded, double-encoded, and invalid extract results', () {
      final single = JsInjector.parseExtractResult(
        '{"source":"assistant","text":"Hello from AI"}',
      );
      expect(single.source, 'assistant');
      expect(single.text, 'Hello from AI');

      final doubleEncoded = JsInjector.parseExtractResult(
        '"{\\"source\\":\\"selection\\",\\"text\\":\\"Copied bit\\"}"',
      );
      expect(doubleEncoded.source, 'selection');
      expect(doubleEncoded.text, 'Copied bit');

      final invalid = JsInjector.parseExtractResult('not-json');
      expect(invalid.source, 'none');
      expect(invalid.text, isEmpty);
    });
  });

  group('StorageService', () {
    test('persists preferences and handles corrupted history JSON safely', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'ajaydx_history_v1': '{broken json',
      });
      final storage = await StorageService.create();
      expect(storage.loadHistory(), isEmpty);

      await storage.saveLanguage(AppLanguage.hi);
      await storage.saveAutoSend(true);
      await storage.saveDesktopMode(true);
      expect(storage.loadLanguage(), AppLanguage.hi);
      expect(storage.loadAutoSend(), isTrue);
      expect(storage.loadDesktopMode(), isTrue);

      var items = await storage.addHistoryItem(const <PromptHistoryItem>[], 'First');
      items = await storage.addHistoryItem(items, 'Second');
      items = await storage.addHistoryItem(items, 'First');
      expect(items.length, 2);
      expect(items.first.text, 'First');
      expect(storage.loadLastPrompt(), 'First');

      items = await storage.deleteHistoryItem(items, items.first.id);
      expect(items.length, 1);
      expect(items.first.text, 'Second');

      await storage.clearHistory();
      expect(storage.loadHistory(), isEmpty);
    });
  });

  group('Core UI widgets', () {
    testWidgets('LanguageTogglePill, AiTabBar, QuickActionBar, UnifiedComposer render cleanly', (
      WidgetTester tester,
    ) async {
      int selectedTab = 0;
      bool micTapped = false;
      bool sendTapped = false;
      final controller = TextEditingController();
      final focusNode = FocusNode();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            appBar: AppBar(
              title: const NeonWordmark(),
              actions: <Widget>[
                LanguageTogglePill(isHindi: false, onToggle: () {}),
              ],
            ),
            body: Column(
              children: <Widget>[
                AiTabBar(
                  services: kAiServices,
                  activeIndex: selectedTab,
                  mountedIndices: const <int>{0},
                  statuses: const <String, AiDispatchStatus>{
                    'chatgpt': AiDispatchStatus.filled,
                    'gemini': AiDispatchStatus.queued,
                  },
                  strings: AppStrings.en,
                  onTabSelected: (index) => selectedTab = index,
                ),
                const Expanded(child: SizedBox.shrink()),
                QuickActionBar(
                  strings: AppStrings.en,
                  onPrev: () {},
                  onNext: () {},
                  onCopyReply: () {},
                  onShare: () {},
                  onRePaste: () {},
                ),
                UnifiedComposer(
                  controller: controller,
                  focusNode: focusNode,
                  strings: AppStrings.en,
                  isListening: false,
                  isSending: false,
                  onMicTap: () => micTapped = true,
                  onSendTap: () => sendTapped = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('AjayDX'), findsOneWidget);
      expect(find.text('ChatGPT'), findsOneWidget);
      expect(find.text('Filled'), findsOneWidget);
      expect(find.text('Queued'), findsOneWidget);
      expect(find.text('Copy Reply'), findsOneWidget);

      await tester.tap(find.text('Gemini'));
      expect(selectedTab, 1);

      await tester.tap(find.byIcon(Icons.mic_rounded));
      expect(micTapped, isTrue);

      await tester.tap(find.byIcon(Icons.send_rounded));
      expect(sendTapped, isTrue);

      controller.dispose();
      focusNode.dispose();
    });

    testWidgets('HistoryDrawer filters items in real time', (WidgetTester tester) async {
      final items = <PromptHistoryItem>[
        PromptHistoryItem(
          id: '1',
          text: 'Explain Flutter IndexedStack',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
        PromptHistoryItem(
          id: '2',
          text: 'Write a Hindi poem',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
      ];

      String? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: HistoryDrawer(
              items: items,
              strings: AppStrings.en,
              onSelectPrompt: (text) => picked = text,
              onDeleteItem: (_) {},
              onClearAll: () {},
            ),
          ),
        ),
      );

      expect(find.text('Explain Flutter IndexedStack'), findsOneWidget);
      expect(find.text('Write a Hindi poem'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'hindi');
      await tester.pump();
      expect(find.text('Explain Flutter IndexedStack'), findsNothing);
      expect(find.text('Write a Hindi poem'), findsOneWidget);

      await tester.tap(find.text('Write a Hindi poem'));
      expect(picked, 'Write a Hindi poem');
    });
  });
}
