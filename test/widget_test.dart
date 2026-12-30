import 'package:ajaydx/controllers/ajaydx_controller.dart';
import 'package:ajaydx/i18n/app_strings.dart';
import 'package:ajaydx/models/ai_bot.dart';
import 'package:ajaydx/services/js_injector.dart';
import 'package:ajaydx/services/mix_engine.dart';
import 'package:ajaydx/services/storage_service.dart';
import 'package:ajaydx/theme/app_theme.dart';
import 'package:ajaydx/widgets/ai_tab_bar.dart';
import 'package:ajaydx/widgets/history_drawer.dart';
import 'package:ajaydx/widgets/mix_reply_view.dart';
import 'package:ajaydx/widgets/neon_wordmark.dart';
import 'package:ajaydx/widgets/unified_composer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBridge implements BotWebBridge {
  _FakeBridge({
    this.fillResult = 'filled',
    this.inspectJson = '{"state":"ok","text":"Sample reply"}',
    this.delay = Duration.zero,
  });

  String fillResult;
  final String submitResult = 'sent';
  String inspectJson;
  Duration delay;
  final bool canBack = false;
  final List<String> calls = <String>[];
  int reloadCount = 0;

  @override
  Future<dynamic> evaluateJs(String script) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (script.contains('execCommand')) {
      calls.add('fill');
      return fillResult;
    }
    if (script.contains('enter_fallback')) {
      calls.add('submit');
      return submitResult;
    }
    calls.add('inspect');
    return inspectJson;
  }

  @override
  Future<void> reload() async {
    reloadCount++;
  }

  @override
  Future<bool> canGoBack() async => canBack;

  @override
  Future<void> goBack() async {}

  @override
  Future<String?> getCurrentUrl() async => 'https://example.com';
}

Future<StorageService> _makeStorage([Map<String, Object>? initial]) async {
  SharedPreferences.setMockInitialValues(initial ?? <String, Object>{});
  return StorageService.create();
}

void main() {
  group('Exact 3 active bots + Mix Reply default', () {
    test(
      'defines only ChatGPT, Gemini, and Perplexity with tab indices 1..3',
      () {
        expect(kAiBots.length, 3);
        expect(kAiBots.map((b) => b.name).toList(), <String>[
          'ChatGPT',
          'Gemini',
          'Perplexity',
        ]);
        expect(kAiBots.map((b) => b.url).toList(), <String>[
          'https://chatgpt.com',
          'https://gemini.google.com',
          'https://www.perplexity.ai',
        ]);
        expect(kAiBots.map((b) => b.tabIndex).toList(), <int>[1, 2, 3]);
      },
    );

    test('controller defaults to tab 0 (Mix Reply)', () async {
      final storage = await _makeStorage();
      final ctrl = AjaydxController(
        storage: storage,
        enableStaggeredBoot: false,
      );
      expect(ctrl.activeTab.value, 0);
      expect(ctrl.mountedBots.value, isEmpty);
      ctrl.dispose();
    });
  });

  group('Parallel dispatch, Auto-Fill vs Auto-Send & Pending Queue', () {
    test(
      'broadcasts in parallel via Future.wait and respects Auto-Send',
      () async {
        final storage = await _makeStorage(<String, Object>{
          'ajaydx_auto_send': true,
        });
        final ctrl = AjaydxController(
          storage: storage,
          enableStaggeredBoot: false,
          submitDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clipboardWriter: (_) async {},
          cacheCleaner: () async {},
        );

        final bridges = <AiBotId, _FakeBridge>{};
        for (final bot in kAiBots) {
          final bridge = _FakeBridge(delay: const Duration(milliseconds: 60));
          bridges[bot.id] = bridge;
          ctrl.attachBridge(bot.id, bridge);
          await ctrl.onBotLoadStop(bot.id);
        }

        await ctrl.setAutoSend(true);
        final sw = Stopwatch()..start();
        final res = await ctrl.sendPrompt('What is Flutter?');
        sw.stop();

        expect(res.accepted, isTrue);
        expect(res.hadQueued, isFalse);
        // 3 bots x 2 sequential calls each with 60ms delay would be >=360ms if sequential.
        expect(sw.elapsedMilliseconds, lessThan(320));
        for (final bot in kAiBots) {
          expect(bridges[bot.id]!.calls, <String>['fill', 'submit']);
          expect(ctrl.botNotifiers[bot.id]!.value.status, BotStatus.generating);
        }
        ctrl.dispose();
      },
    );

    test('Auto-Fill fills input boxes only without submitting', () async {
      final storage = await _makeStorage();
      final ctrl = AjaydxController(
        storage: storage,
        enableStaggeredBoot: false,
        submitDelay: Duration.zero,
        clipboardWriter: (_) async {},
        cacheCleaner: () async {},
      );

      final bridges = <AiBotId, _FakeBridge>{};
      for (final bot in kAiBots) {
        final bridge = _FakeBridge();
        bridges[bot.id] = bridge;
        ctrl.attachBridge(bot.id, bridge);
        await ctrl.onBotLoadStop(bot.id);
      }

      await ctrl.setAutoSend(false);
      await ctrl.sendPrompt('Draft only prompt');

      for (final bot in kAiBots) {
        expect(bridges[bot.id]!.calls, <String>['fill']);
        expect(ctrl.botNotifiers[bot.id]!.value.status, BotStatus.done);
      }
      ctrl.dispose();
    });

    test(
      'Pending Prompt Queue auto-flushes when bot finishes loading',
      () async {
        final storage = await _makeStorage();
        final ctrl = AjaydxController(
          storage: storage,
          enableStaggeredBoot: false,
          submitDelay: Duration.zero,
          flushSettleDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clipboardWriter: (_) async {},
          cacheCleaner: () async {},
        );

        await ctrl.setAutoSend(true);
        final res = await ctrl.sendPrompt('Queued hello');
        expect(res.accepted, isTrue);
        expect(res.hadQueued, isTrue);
        expect(
          ctrl.botNotifiers[AiBotId.gemini]!.value.status,
          BotStatus.queued,
        );
        expect(ctrl.pendingPromptFor(AiBotId.gemini), 'Queued hello');

        final geminiBridge = _FakeBridge();
        ctrl.attachBridge(AiBotId.gemini, geminiBridge);
        await ctrl.onBotLoadStop(AiBotId.gemini);

        expect(ctrl.pendingPromptFor(AiBotId.gemini), isNull);
        expect(geminiBridge.calls, <String>['fill', 'submit']);
        expect(
          ctrl.botNotifiers[AiBotId.gemini]!.value.status,
          BotStatus.generating,
        );
        ctrl.dispose();
      },
    );

    test('marks loginNeeded when fill fails on login/captcha page', () async {
      final storage = await _makeStorage();
      final ctrl = AjaydxController(
        storage: storage,
        enableStaggeredBoot: false,
        submitDelay: Duration.zero,
        clipboardWriter: (_) async {},
        cacheCleaner: () async {},
      );

      final loginBridge = _FakeBridge(
        fillResult: 'not_found',
        inspectJson: '{"state":"login","text":""}',
      );
      ctrl.attachBridge(AiBotId.chatgpt, loginBridge);
      await ctrl.onBotLoadStop(AiBotId.chatgpt);

      await ctrl.sendPrompt('Hello');
      expect(
        ctrl.botNotifiers[AiBotId.chatgpt]!.value.status,
        BotStatus.loginNeeded,
      );
      ctrl.dispose();
    });
  });

  group('Legacy 6-bot history safety', () {
    test('decodes old entries and silently ignores removed bot keys', () async {
      const legacyJson = '''
      [
        {
          "id": "old_1",
          "text": "Explain quantum computing",
          "timestampMs": 1730000000000,
          "replies": {
            "chatgpt": "Uses qubits for superposition.",
            "gemini": "Quantum bits process parallel states.",
            "deepseek": "Legacy reply to ignore",
            "claude": "Legacy reply to ignore",
            "grok": "Legacy reply to ignore"
          }
        },
        {
          "id": "bad_entry",
          "text": ""
        }
      ]
      ''';

      final storage = await _makeStorage(<String, Object>{
        'ajaydx_history_v1': legacyJson,
      });
      final items = storage.loadHistory();
      expect(items.length, 1);
      expect(items.first.text, 'Explain quantum computing');
      expect(items.first.replies.keys.toSet(), <AiBotId>{
        AiBotId.chatgpt,
        AiBotId.gemini,
      });
    });

    test('survives corrupted JSON safely', () async {
      final storage = await _makeStorage(<String, Object>{
        'ajaydx_history_v1': '{invalid',
      });
      expect(storage.loadHistory(), isEmpty);
    });
  });

  group('Local Common Points & JS Injector', () {
    test('extracts shared overlapping key points offline from 2+ bots', () {
      final points = MixEngine.extractCommonPoints(<AiBotId, String>{
        AiBotId.chatgpt: 'Regular daily exercise improves heart health and boosts daily energy.\nDrink plenty of clean water every day.\nCopy',
        AiBotId.gemini: 'Daily exercise improves heart health and raises energy levels.\nSleep seven to eight hours each night.',
        AiBotId.perplexity: 'Regular exercise strongly improves heart health and energy.\nEat balanced protein and fiber meals.',
      });

      expect(points, isNotEmpty);
      expect(points.first.toLowerCase(), contains('exercise'));
      expect(points.first.toLowerCase(), contains('heart'));
    });

    test('cleans UI chrome lines and duplicate whitespace', () {
      final cleaned = MixEngine.cleanExtractedText(
        'Copy\n\nFlutter   is   fast.\nFlutter   is   fast.\nRegenerate\n\n\nWorks on Android.',
      );
      expect(cleaned, 'Flutter is fast.\n\nWorks on Android.');
    });

    test('safely escapes Hindi and quotes in JsInjector and parses double-encoded JSON', () {
      final fill = JsInjector.buildFillScript('नमस्ते "AjayDX"\nलाइन 2');
      expect(fill, contains(r'\"AjayDX\"'));
      expect(fill, contains(r'\n'));
      expect(fill, contains('नमस्ते'));

      final parsed = JsInjector.parseInspectResult(
        '"{\\"state\\":\\"ok\\",\\"text\\":\\"Hello world\\"}"',
      );
      expect(parsed.state, 'ok');
      expect(parsed.text, 'Hello world');
    });
  });

  group('English & Hindi localization completeness', () {
    test('covers tabs, status badges, and Smart Mix labels in EN & HI', () {
      expect(AppLanguage.en.speechLocale, 'en_IN');
      expect(AppLanguage.hi.speechLocale, 'hi_IN');
      for (final status in BotStatus.values) {
        expect(AppStrings.en.statusLabel(status), isNotEmpty);
        expect(AppStrings.hi.statusLabel(status), isNotEmpty);
      }
      expect(AppStrings.en.mixTab, 'Mix Reply');
      expect(AppStrings.hi.mixTab, 'मिक्स जवाब');
      expect(AppStrings.en.smartMixButton, contains('Smart Mix'));
      expect(AppStrings.hi.smartMixButton, contains('स्मार्ट मिक्स'));
      for (final target in SmartMixTarget.values) {
        expect(AppStrings.en.targetLabel(target), isNotEmpty);
        expect(AppStrings.hi.targetLabel(target), isNotEmpty);
      }
    });
  });

  group('UI widgets smoke tests', () {
    testWidgets(
      'renders 4-tab bar, MixReplyView, and UnifiedComposer cleanly',
      (WidgetTester tester) async {
        final storage = await _makeStorage();
        final ctrl = AjaydxController(
          storage: storage,
          enableStaggeredBoot: false,
          clipboardWriter: (_) async {},
          cacheCleaner: () async {},
        );
        final textCtrl = TextEditingController();
        final focusNode = FocusNode();
        final listening = ValueNotifier<bool>(false);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              appBar: AppBar(title: const NeonWordmark()),
              body: Column(
                children: <Widget>[
                  AiTabBar(
                    activeTabNotifier: ctrl.activeTab,
                    botNotifiers: ctrl.botNotifiers,
                    strings: AppStrings.en,
                    onSelectTab: ctrl.selectTab,
                  ),
                  Expanded(
                    child: MixReplyView(
                      controller: ctrl,
                      strings: AppStrings.en,
                      onCopyText: (_) {},
                      onShareText: (_) {},
                      onCopyMix: () {},
                      onShareMix: () {},
                      onRefreshExtract: () {},
                      onSmartMix: () {},
                      onOpenBotTab: (bot) => ctrl.selectTab(bot.tabIndex),
                      onRetryBot: (_) {},
                      onCopyPrompt: () {},
                    ),
                  ),
                  UnifiedComposer(
                    controller: textCtrl,
                    focusNode: focusNode,
                    strings: AppStrings.en,
                    autoSendNotifier: ctrl.autoSend,
                    isListeningNotifier: listening,
                    isSendingNotifier: ctrl.isSending,
                    onToggleAutoSend: () {},
                    onPasteTap: () {},
                    onClearTap: () {},
                    onMicTap: () {},
                    onSendTap: () {},
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('AjayDX'), findsOneWidget);
        expect(find.text('Mix Reply'), findsOneWidget);
        expect(find.text('ChatGPT'), findsWidgets);
        expect(find.text('Gemini'), findsWidgets);
        expect(find.text('Perplexity'), findsWidgets);
        expect(find.text('Smart Mix (1 Final Answer)'), findsOneWidget);

        await tester.tap(find.text('Gemini').first);
        expect(ctrl.activeTab.value, 2);

        listening.dispose();
        textCtrl.dispose();
        focusNode.dispose();
        ctrl.dispose();
      },
    );

    testWidgets('HistoryDrawer searches and triggers Copy/Share/Reuse', (
      WidgetTester tester,
    ) async {
      final items = <PromptHistoryItem>[
        PromptHistoryItem(
          id: '1',
          text: 'Compare Flutter and Kotlin',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
        PromptHistoryItem(
          id: '2',
          text: 'Hindi essay on AI',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
      ];

      String? selected;
      String? copied;
      String? shared;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: HistoryDrawer(
              items: items,
              strings: AppStrings.en,
              onSelectPrompt: (v) => selected = v,
              onCopyPrompt: (v) => copied = v,
              onSharePrompt: (v) => shared = v,
              onDeleteItem: (_) {},
              onClearAll: () {},
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'hindi');
      await tester.pump();
      expect(find.text('Compare Flutter and Kotlin'), findsNothing);
      expect(find.text('Hindi essay on AI'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.content_copy_rounded));
      expect(copied, 'Hindi essay on AI');
      await tester.tap(find.byIcon(Icons.share_rounded));
      expect(shared, 'Hindi essay on AI');
      await tester.tap(find.text('Hindi essay on AI'));
      expect(selected, 'Hindi essay on AI');
    });
  });
}
