import '../models/ai_bot.dart';

enum AppLanguage {
  en('en', 'en_IN'),
  hi('hi', 'hi_IN');

  const AppLanguage(this.code, this.speechLocale);

  final String code;
  final String speechLocale;

  static AppLanguage fromCode(String? code) {
    return code == 'hi' ? AppLanguage.hi : AppLanguage.en;
  }
}

/// Complete English & natural Hindi UI dictionary for AjayDX (3 bots + Mix Reply).
class AppStrings {
  const AppStrings._(this.lang);

  final AppLanguage lang;

  static const AppStrings en = AppStrings._(AppLanguage.en);
  static const AppStrings hi = AppStrings._(AppLanguage.hi);

  static AppStrings of(AppLanguage lang) => lang == AppLanguage.hi ? hi : en;

  bool get isHindi => lang == AppLanguage.hi;

  // Brand & Top Bar
  String get appName => 'AjayDX';
  String get mixTab => isHindi ? 'मिक्स जवाब' : 'Mix Reply';
  String get historyTooltip => isHindi ? 'इतिहास' : 'History';
  String get settingsTooltip => isHindi ? 'सेटिंग्स' : 'Settings';

  // Status Badges
  String statusLabel(BotStatus status) {
    return switch (status) {
      BotStatus.idle => isHindi ? 'तैयार' : 'Idle',
      BotStatus.queued => isHindi ? 'कतार में' : 'Queued',
      BotStatus.sending => isHindi ? 'भेज रहा है' : 'Sending',
      BotStatus.generating => isHindi ? 'लिख रहा है...' : 'Generating...',
      BotStatus.done => isHindi ? 'पूरा' : 'Done',
      BotStatus.loginNeeded => isHindi ? 'लॉगिन ज़रूरी' : 'Login Needed',
      BotStatus.pasteManually =>
        isHindi ? 'मैन्युअल पेस्ट करें' : 'Paste Manually',
      BotStatus.error => isHindi ? 'त्रुटि' : 'Error',
    };
  }

  // Mix Reply Screen
  String get copyMix => isHindi ? 'मिक्स कॉपी' : 'Copy Mix';
  String get shareMix => isHindi ? 'मिक्स शेयर' : 'Share Mix';
  String get refreshExtract => isHindi ? 'रिफ्रेश' : 'Refresh';
  String get smartMixButton =>
      isHindi ? 'स्मार्ट मिक्स (1 पक्का जवाब)' : 'Smart Mix (1 Final Answer)';
  String get commonPointsTitle =>
      isHindi ? 'सभी में कॉमन पॉइंट्स' : 'Quick Common Points';
  String get commonPointsSubtitle => isHindi
      ? '2+ जवाबों से ऑफ़लाइन निकाले गए मिलते-जुलते मुख्य बिंदु'
      : 'Shared key points extracted offline from 2+ completed replies';
  String get mixEmptyPromptTitle => isHindi
      ? 'एक सवाल लिखें, तीनों AI से जवाब पाएँ'
      : 'Ask once, compare 3 AIs instantly';
  String get mixEmptyPromptSubtitle => isHindi
      ? 'ChatGPT, Gemini और Perplexity एक साथ जवाब देंगे। हर टैब लॉगिन सेशन सेव रखता है।'
      : 'Your question goes to ChatGPT, Gemini, and Perplexity in parallel with saved logins.';
  String get lastQuestionLabel => isHindi ? 'आपका सवाल:' : 'Question:';
  String get cardEmptyIdle => isHindi
      ? 'जवाब अभी खाली है। नीचे अपना सवाल भेजें।'
      : 'No reply yet. Send a question below.';
  String get cardQueuedNote => isHindi
      ? 'यह टैब लोड हो रहा है — तैयार होते ही सवाल अपने आप भेजा जाएगा।'
      : 'Loading this bot — your prompt will fire automatically once ready.';
  String get cardGeneratingNote => isHindi
      ? 'जवाब तैयार हो रहा है... थोड़ा इंतज़ार करें।'
      : 'Extracting response as it streams...';
  String get cardLoginNote => isHindi
      ? 'इस AI में लॉगिन या कैप्चा पूरा करें। "टैब खोलें" पर दबाएँ या प्रॉम्प्ट कॉपी करें।'
      : 'Sign in or finish verification in this bot tab. Tap Open Tab or copy your prompt.';
  String get cardPasteManualNote => isHindi
      ? 'प्रॉम्प्ट अपने आप बॉक्स में नहीं जा सका। कॉपी करके टैब में पेस्ट करें।'
      : 'Could not auto-fill this input box. Copy the prompt and paste it in the bot tab.';
  String get cardErrorNote => isHindi
      ? 'लोड होने में समस्या आई। इंटरनेट जाँचें और फिर कोशिश करें।'
      : 'Could not load this bot. Check your connection and tap Retry.';

  // Card Buttons
  String get copy => isHindi ? 'कॉपी' : 'Copy';
  String get share => isHindi ? 'शेयर' : 'Share';
  String get retry => isHindi ? 'फिर कोशिश' : 'Retry';
  String get openTab => isHindi ? 'टैब खोलें' : 'Open Tab';
  String get copyPrompt => isHindi ? 'प्रॉम्प्ट कॉपी' : 'Copy Prompt';
  String get openInBrowser =>
      isHindi ? 'ब्राउज़र में खोलें' : 'Open in Browser';

  // Composer
  String get composerHint => isHindi
      ? 'तीनों AI के लिए एक सवाल लिखें...'
      : 'Ask ChatGPT, Gemini & Perplexity...';
  String get micListeningHint => isHindi
      ? 'सुन रहा हूँ... रोकने के लिए टैप करें'
      : 'Listening... tap to stop';
  String get micTooltip => isHindi ? 'वॉइस टाइपिंग' : 'Voice Typing';
  String get pasteTooltip => isHindi ? 'पेस्ट करें' : 'Paste';
  String get clearTooltip => isHindi ? 'साफ़ करें' : 'Clear';
  String get sendTooltip => isHindi ? 'तीनों AI को भेजें' : 'Send to all 3 AIs';
  String get autoSendPill => isHindi ? 'ऑटो-सेंड' : 'Auto-Send';
  String get autoFillPill => isHindi ? 'ऑटो-फ़िल' : 'Auto-Fill';

  // Offline / WebView Card
  String offlineTitle(String botName) =>
      isHindi ? '$botName लोड नहीं हो सका' : 'Unable to load $botName';
  String get offlineMessage => isHindi
      ? 'अपना इंटरनेट कनेक्शन जाँचें और फिर कोशिश करें।'
      : 'Check your internet connection and tap Retry.';

  // History Drawer
  String get historyTitle => isHindi ? 'इतिहास' : 'History';
  String historyCount(int count) => isHindi ? '$count सेव' : '$count saved';
  String get searchHistoryHint =>
      isHindi ? 'पुराने सवाल खोजें...' : 'Search history...';
  String get clearAll => isHindi ? 'सब मिटाएँ' : 'Clear All';
  String get historyEmptyTitle =>
      isHindi ? 'अभी कोई इतिहास नहीं है' : 'No history yet';
  String get historyEmptySubtitle => isHindi
      ? 'आपके भेजे गए सवाल यहाँ अपने आप सेव होंगे।'
      : 'Sent prompts are saved here automatically.';
  String get noSearchMatches =>
      isHindi ? 'कोई मिलता सवाल नहीं मिला' : 'No matching prompts';
  String get reusePrompt => isHindi ? 'इस्तेमाल करें' : 'Reuse';
  String get delete => isHindi ? 'हटाएँ' : 'Delete';
  String get cancel => isHindi ? 'रद्द करें' : 'Cancel';
  String get clearHistoryDialogTitle =>
      isHindi ? 'पूरा इतिहास मिटाएँ?' : 'Clear all history?';
  String get clearHistoryDialogBody => isHindi
      ? 'सभी सेव किए गए सवाल हमेशा के लिए हट जाएँगे।'
      : 'This permanently deletes all saved prompts on this device.';

  // Settings Sheet
  String get settingsTitle => isHindi ? 'सेटिंग्स' : 'Settings';
  String get languageLabel => isHindi ? 'भाषा / Language' : 'Language';
  String get englishOption => 'English';
  String get hindiOption => 'हिन्दी';
  String get defaultSendModeLabel =>
      isHindi ? 'डिफ़ॉल्ट सेंड मोड' : 'Default Send Mode';
  String get sendModeAutoSendDesc => isHindi
      ? 'प्रॉम्प्ट भरकर अपने आप भेजता है'
      : 'Fills prompt and clicks Send automatically';
  String get sendModeAutoFillDesc => isHindi
      ? 'सिर्फ बॉक्स भरता है (भेजना खुद दबाएँ)'
      : 'Fills prompt only so you tap Send';
  String get smartMixTargetLabel =>
      isHindi ? 'स्मार्ट मिक्स टारगेट AI' : 'Smart Mix Target Bot';
  String targetLabel(SmartMixTarget target) {
    return switch (target) {
      SmartMixTarget.auto => isHindi ? 'ऑटो (Gemini / ChatGPT)' : 'Auto',
      SmartMixTarget.gemini => 'Gemini',
      SmartMixTarget.chatgpt => 'ChatGPT',
      SmartMixTarget.perplexity => 'Perplexity',
    };
  }

  String get reloadAllBots =>
      isHindi ? 'तीनों AI रीलोड करें' : 'Reload All Bots';
  String get clearCacheCookies =>
      isHindi ? 'कैश और कुकीज़ साफ़ करें' : 'Clear WebView Cache / Cookies';
  String get clearCacheDialogTitle =>
      isHindi ? 'कैश और कुकीज़ साफ़ करें?' : 'Clear cache and cookies?';
  String get clearCacheDialogBody => isHindi
      ? 'इससे तीनों AI वेबसाइटों का लॉगिन सेशन हट सकता है और आपको फिर से लॉगिन करना पड़ सकता है।'
      : 'This clears saved WebView data and may sign you out of ChatGPT, Gemini, and Perplexity.';
  String get clearConfirm => isHindi ? 'साफ़ करें' : 'Clear';
  String get appInfoTitle => isHindi ? 'ऐप जानकारी' : 'App Info';
  String get appInfoValue => 'AjayDX • v1.0.0';

  // SnackBars & Errors
  String get copied => isHindi ? 'कॉपी हो गया' : 'Copied to clipboard';
  String get promptCopied =>
      isHindi ? 'प्रॉम्प्ट कॉपी हो गया' : 'Prompt copied';
  String get nothingToCopy =>
      isHindi ? 'कॉपी करने के लिए अभी कुछ नहीं है' : 'Nothing to copy yet';
  String get nothingToShare =>
      isHindi ? 'शेयर करने के लिए अभी कुछ नहीं है' : 'Nothing to share yet';
  String get sentToAllBots => isHindi
      ? 'तीनों AI को एक साथ भेजा जा रहा है'
      : 'Sending to all 3 bots in parallel';
  String get filledAllBots => isHindi
      ? 'तीनों AI के बॉक्स में प्रॉम्प्ट भरने की कोशिश हुई'
      : 'Filling prompt in all 3 bots';
  String get queuedBotsNotice => isHindi
      ? 'कुछ AI लोड हो रहे हैं — तैयार होते ही सवाल भेजा जाएगा'
      : 'Queued for bots that are still loading';
  String get refreshingReplies => isHindi
      ? 'ताज़ा जवाब निकाले जा रहे हैं...'
      : 'Refreshing extracted replies...';
  String smartMixSent(String botName) => isHindi
      ? 'स्मार्ट मिक्स प्रॉम्प्ट $botName में भेजा गया'
      : 'Smart Mix sent to $botName';
  String get smartMixNeedsReply => isHindi
      ? 'स्मार्ट मिक्स के लिए पहले कम से कम 1 जवाब पूरा होने दें'
      : 'Wait for at least 1 bot reply before running Smart Mix';
  String get smartMixNoBotReady => isHindi
      ? 'कोई AI तैयार नहीं है — प्रॉम्प्ट कॉपी कर दिया गया है'
      : 'No bot is ready — Smart Mix prompt copied';
  String get allBotsReloaded =>
      isHindi ? 'तीनों AI रीलोड हो रहे हैं' : 'Reloading all 3 bots';
  String get cacheCleared => isHindi
      ? 'कैश और कुकीज़ साफ़ हो गए'
      : 'WebView cache and cookies cleared';
  String get historyCleared =>
      isHindi ? 'पूरा इतिहास साफ़ हो गया' : 'History cleared';
  String get itemDeleted =>
      isHindi ? 'इतिहास से हटाया गया' : 'Deleted from history';
  String get promptLoadedToBox =>
      isHindi ? 'सवाल बॉक्स में आ गया' : 'Prompt loaded into composer';
  String get clipboardEmpty =>
      isHindi ? 'क्लिपबोर्ड खाली है' : 'Clipboard is empty';
  String get browserLaunchFailed =>
      isHindi ? 'ब्राउज़र में नहीं खुल सका' : 'Could not open in browser';
  String get pressBackAgainToExit => isHindi
      ? 'बाहर निकलने के लिए बैक फिर से दबाएँ'
      : 'Press back again to exit AjayDX';
  String get micPermissionDenied => isHindi
      ? 'माइक्रोफ़ोन अनुमति नहीं मिली। कृपया सेटिंग्स में अनुमति दें।'
      : 'Microphone permission denied. Enable it in Settings.';
  String get speechUnavailable => isHindi
      ? 'इस फ़ोन पर वॉइस टाइपिंग उपलब्ध नहीं है।'
      : 'Voice typing is unavailable on this device.';
  String get speechError => isHindi
      ? 'आवाज़ पहचानने में दिक्कत आई। फिर कोशिश करें।'
      : 'Could not recognize speech. Please try again.';
  String autoSendToggled(bool enabled) => enabled
      ? (isHindi ? 'ऑटो-सेंड चालू' : 'Auto-Send enabled')
      : (isHindi ? 'ऑटो-फ़िल चालू' : 'Auto-Fill enabled');

  // Relative timestamps
  String formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) {
      return isHindi ? 'अभी-अभी' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isHindi ? '$m मि. पहले' : '${m}m ago';
    }
    if (diff.inHours < 24 && now.day == dt.day) {
      final h = diff.inHours;
      return isHindi ? '$h घंटे पहले' : '${h}h ago';
    }
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$dd/$mo $hh:$mm';
  }
}
