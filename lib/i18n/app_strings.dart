import '../models/ai_service.dart';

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

/// Centralized English & Hindi (Devanagari) localization dictionary.
class AppStrings {
  const AppStrings._(this.lang);

  final AppLanguage lang;

  static const AppStrings en = AppStrings._(AppLanguage.en);
  static const AppStrings hi = AppStrings._(AppLanguage.hi);

  static AppStrings of(AppLanguage lang) => lang == AppLanguage.hi ? hi : en;

  bool get isHindi => lang == AppLanguage.hi;

  // Brand & Top Bar
  String get appName => 'AjayDX';
  String get historyTooltip => isHindi ? 'इतिहास खोलें' : 'Open History';
  String get menuTooltip => isHindi ? 'मेनू' : 'More Options';

  // Overflow Menu
  String get reloadCurrentAi =>
      isHindi ? 'मौजूदा AI रीलोड करें' : 'Reload Current AI';
  String get autoSendLabel =>
      isHindi ? 'ऑटो-सेंड मोड' : 'Try Auto-Send Mode';
  String get autoFillLabel =>
      isHindi ? 'ऑटो-फ़िल मोड (सुरक्षित)' : 'Auto-Fill Mode (Safest)';
  String get on => isHindi ? 'चालू' : 'ON';
  String get off => isHindi ? 'बंद' : 'OFF';
  String get openInBrowser =>
      isHindi ? 'ब्राउज़र में खोलें' : 'Open in Browser';
  String get desktopMode => isHindi ? 'डेस्कटॉप मोड' : 'Desktop Mode';
  String get mobileMode => isHindi ? 'मोबाइल मोड' : 'Mobile Mode';
  String get clearCurrentCache =>
      isHindi ? 'मौजूदा कैश साफ़ करें' : 'Clear Current Cache';
  String get loginHelp => isHindi ? 'लॉगिन मदद' : 'Login Help';

  // Tab Status Labels
  String statusLabel(AiDispatchStatus status) {
    return switch (status) {
      AiDispatchStatus.idle => '',
      AiDispatchStatus.filled => isHindi ? 'भरा गया' : 'Filled',
      AiDispatchStatus.sent => isHindi ? 'भेजा गया' : 'Sent',
      AiDispatchStatus.queued => isHindi ? 'कतार में' : 'Queued',
      AiDispatchStatus.copied =>
        isHindi ? 'कॉपी - पेस्ट करें' : 'Copied - Paste',
    };
  }

  // Quick Action Bar
  String get prevAi => isHindi ? 'पिछला' : 'Prev AI';
  String get nextAi => isHindi ? 'अगला' : 'Next AI';
  String get copyReply => isHindi ? 'जवाब कॉपी' : 'Copy Reply';
  String get share => isHindi ? 'शेयर' : 'Share';
  String get rePaste => isHindi ? 'री-पेस्ट' : 'Re-Paste';

  // Unified Composer
  String get composerHint => isHindi
      ? 'सभी 6 AI के लिए एक सवाल लिखें...'
      : 'Ask all 6 AIs at once...';
  String get micListeningHint =>
      isHindi ? 'सुन रहा हूँ... रोकने के लिए टैप करें' : 'Listening... tap mic to stop';
  String get micTooltip => isHindi ? 'वॉइस टाइपिंग' : 'Voice Typing';
  String get sendTooltip => isHindi ? 'सभी AI को भेजें' : 'Send to All AIs';

  // SnackBars & Feedback
  String get filledAndCopied =>
      isHindi ? 'भर दिया गया और कॉपी हो गया' : 'Filled & Copied';
  String get sentAndCopied =>
      isHindi ? 'भेज दिया गया और कॉपी हो गया' : 'Sent & Copied';
  String get queuedAndCopied => isHindi
      ? 'कॉपी हुआ और बाकी AI के लिए कतार में जोड़ा गया'
      : 'Copied & queued for unopened AIs';
  String get replyCopied =>
      isHindi ? 'जवाब क्लिपबोर्ड पर कॉपी हो गया' : 'Reply copied to clipboard';
  String get selectionCopied =>
      isHindi ? 'चुना हुआ टेक्स्ट कॉपी हो गया' : 'Selected text copied';
  String get rePasteFilled =>
      isHindi ? 'आखिरी प्रॉम्प्ट फिर से भर दिया गया' : 'Last prompt re-pasted';
  String get rePasteCopiedOnly => isHindi
      ? 'प्रॉम्प्ट कॉपी हुआ — बॉक्स में पेस्ट करें'
      : 'Prompt copied — paste into the chat box';
  String get noLastPrompt =>
      isHindi ? 'अभी तक कोई प्रॉम्प्ट नहीं भेजा गया' : 'No prompt sent yet';
  String get cacheCleared => isHindi
      ? 'कैश साफ़ हो गया और पेज रीलोड हो रहा है'
      : 'Cache cleared & reloading tab';
  String get nothingToShare =>
      isHindi ? 'शेयर करने के लिए अभी कुछ नहीं मिला' : 'Nothing to share yet';
  String get browserLaunchFailed => isHindi
      ? 'ब्राउज़र में नहीं खुल सका'
      : 'Could not open in external browser';
  String get pressBackAgainToExit => isHindi
      ? 'बाहर निकलने के लिए बैक फिर से दबाएँ'
      : 'Press back again to exit AjayDX';
  String autoSendToggled(bool enabled) => enabled
      ? (isHindi
          ? 'ऑटो-सेंड मोड चालू — अब सेंड बटन भी दबाने की कोशिश होगी'
          : 'Auto-Send Mode ON — will try clicking Send')
      : (isHindi
          ? 'ऑटो-फ़िल मोड चालू (सुरक्षित)'
          : 'Auto-Fill Mode ON (safest)');
  String desktopModeToggled(bool enabled) => enabled
      ? (isHindi ? 'डेस्कटॉप मोड चालू' : 'Desktop Mode enabled')
      : (isHindi ? 'मोबाइल मोड चालू' : 'Mobile Mode enabled');
  String promptLoaded(String aiName) => isHindi
      ? '$aiName के लिए प्रॉम्प्ट भरा गया'
      : 'Queued prompt filled in $aiName';

  // Voice Errors
  String get micPermissionDenied => isHindi
      ? 'माइक्रोफ़ोन अनुमति नहीं मिली। कृपया सेटिंग्स में अनुमति दें।'
      : 'Microphone permission denied. Enable it in Settings.';
  String get speechUnavailable => isHindi
      ? 'इस डिवाइस पर वॉइस टाइपिंग उपलब्ध नहीं है।'
      : 'Voice typing is unavailable on this device.';
  String get speechError => isHindi
      ? 'आवाज़ पहचानने में दिक्कत आई। कृपया फिर कोशिश करें।'
      : 'Could not recognize speech. Please try again.';

  // Offline / Error Card
  String offlineTitle(String aiName) =>
      isHindi ? '$aiName लोड नहीं हो सका' : 'Unable to load $aiName';
  String get offlineMessage => isHindi
      ? 'अपना इंटरनेट कनेक्शन जाँचें और फिर से कोशिश करें, या इसे ब्राउज़र में खोलें।'
      : 'Check your internet connection and tap Retry, or open this AI in your browser.';
  String get retry => isHindi ? 'फिर कोशिश करें' : 'Retry';
  String get loadingAi => isHindi ? 'लोड हो रहा है...' : 'Loading...';

  // History Drawer
  String get historyTitle => isHindi ? 'प्रॉम्प्ट इतिहास' : 'Prompt History';
  String historyCount(int count) => isHindi ? '$count सेव' : '$count saved';
  String get searchHistoryHint =>
      isHindi ? 'इतिहास में खोजें...' : 'Search history...';
  String get clearAll => isHindi ? 'सब मिटाएँ' : 'Clear All';
  String get historyEmptyTitle =>
      isHindi ? 'अभी कोई इतिहास नहीं' : 'No history yet';
  String get historyEmptySubtitle => isHindi
      ? 'आपके भेजे गए प्रॉम्प्ट यहाँ अपने आप सेव होंगे।'
      : 'Prompts you send to AIs will be saved here automatically.';
  String get noSearchMatches =>
      isHindi ? 'कोई मिलता-जुलता प्रॉम्प्ट नहीं मिला' : 'No matching prompts found';
  String get promptLoadedToBox =>
      isHindi ? 'प्रॉम्प्ट बॉक्स में लोड हो गया' : 'Prompt loaded into composer';
  String get itemDeleted => isHindi ? 'इतिहास से हटाया गया' : 'Deleted from history';
  String get historyCleared =>
      isHindi ? 'पूरा इतिहास साफ़ हो गया' : 'All history cleared';
  String get clearHistoryDialogTitle =>
      isHindi ? 'पूरा इतिहास मिटाएँ?' : 'Clear all history?';
  String get clearHistoryDialogBody => isHindi
      ? 'यह सभी सेव किए गए प्रॉम्प्ट हमेशा के लिए हटा देगा।'
      : 'This will permanently delete all saved prompts from this device.';
  String get cancel => isHindi ? 'रद्द करें' : 'Cancel';
  String get delete => isHindi ? 'मिटाएँ' : 'Delete';

  // Login Help Dialog
  String get loginHelpTitle => isHindi ? 'लॉगिन मदद' : 'Login Help';
  String get loginHelpBody => isHindi
      ? 'कुछ AI वेबसाइटें (जैसे ChatGPT या Claude) सुरक्षा कारणों से इन-ऐप ब्राउज़र में "Continue with Google" को रोक सकती हैं।\n\n• सबसे आसान तरीका: अपना ईमेल + OTP या पासवर्ड लॉगिन इस्तेमाल करें।\n• अगर OTP भी न आए, तो नीचे से इसे बाहरी ब्राउज़र में खोलें या डेस्कटॉप मोड आज़माएँ।\n• आपका लॉगिन सेशन इस ऐप में सुरक्षित रूप से सेव रहेगा।'
      : 'Some AI websites (like ChatGPT or Claude) may block embedded "Continue with Google" sign-in inside Android WebViews.\n\n• Best fix: Use Email / OTP or password login instead.\n• If a site still blocks sign-in, tap "Open in Browser" below or try switching Desktop/Mobile Mode.\n• Once signed in, your session cookies persist across app restarts.';
  String get gotIt => isHindi ? 'समझ गया' : 'Got it';

  // Reply Fallback Sheet
  String get replySheetTitle =>
      isHindi ? 'जवाब कॉपी / शेयर करें' : 'Copy or Share Reply';
  String get replySheetSubtitle => isHindi
      ? 'जवाब अपने आप नहीं मिल सका। आप वेब पेज से टेक्स्ट कॉपी करके यहाँ पेस्ट या एडिट कर सकते हैं।'
      : 'Could not auto-extract the reply on this page. Select & copy text in the AI tab, then paste/edit here to Copy or Share.';
  String get replySheetHint =>
      isHindi ? 'यहाँ टेक्स्ट पेस्ट या लिखें...' : 'Paste or edit reply text here...';
  String get copy => isHindi ? 'कॉपी' : 'Copy';
  String get pasteFromClipboard => isHindi ? 'पेस्ट करें' : 'Paste';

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
