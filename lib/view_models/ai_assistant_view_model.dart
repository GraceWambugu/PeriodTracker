import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/symptom.dart';
import 'package:intl/intl.dart';


class AiAssistantViewModel {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;
  final bool isPartnerMode;
  final String? memberIdForContext;
  final List<Content> _history = [];
  static const int _maxHistoryTurns = 6;
  static const int _retryDelaySeconds = 20;
  static const int _maxRetries = 0; // 0 = no retry: 1 Send = 1 request, so quota lasts longer
  /// 4 sec cooldown: 15 RPM free tier => 1 per 4 sec. Keeps app responsive while respecting limit.
  static const int _cooldownSeconds = 4;
  static DateTime? _lastRequestTime;

  /// Stable model ID; use a current model (gemini-1.5-flash-latest was deprecated/removed).
  static const String _modelName = 'gemini-2.5-flash';

  /// Single key for stability; comma-separated in .env still supported but we use first only.
  static List<String> _apiKeys = [];
  static int _currentKeyIndex = 0;
  static int _nextStartIndex = 0;

  GenerativeModel? _model;

  /// True if at least one API key was loaded from .env and the model is ready.
  bool get isConfigured => _model != null;

  static const List<String> partnerExampleQuestions = [
    'What should I get her during this period?',
    'How can I support her this week?',
    'What foods might help with cramps?',
    'When might she need more rest?',
  ];

  AiAssistantViewModel({this.isPartnerMode = false, this.memberIdForContext});

  /// Call once when the screen loads. Ensures key is loaded, model is built, and initial messages (from Hive if any) are ready.
  Future<List<Map<String, String>>> init() async {
    _initModel();
    if (_apiKeys.isEmpty) {
      return loadInitialMessages();
    }
    _initializeChat();
    return loadInitialMessages();
  }

  /// Load one clean key from .env for stability. Model is built in _initializeChat with systemInstruction.
  void _initModel() {
    if (_apiKeys.isNotEmpty) return;
    final raw = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
    if (raw.isEmpty) return;
    final key = raw.split(',').first.trim().replaceFirst(RegExp(r'\.$'), '');
    if (key.isEmpty) return;
    _apiKeys = [key];
    _currentKeyIndex = 0;
  }

  /// Only treat as rate limit when we're sure it's 429/quota exhausted — so we don't burn other keys or show wrong message for "invalid key" etc.
  static bool _isRateLimitMessage(String msg) {
    final m = msg.toLowerCase();
    return m.contains('429') ||
        m.contains('resource_exhausted') ||
        m.contains('resource has been exhausted') ||
        (m.contains('quota') && (m.contains('exceeded') || m.contains('limit'))) ||
        m.contains('too many requests');
  }

  void _initializeChat() {
    if (_apiKeys.isEmpty) return;
    final healthSummary = _getHealthSummary();
    final systemText = '''
You are Swan Assistant, a health companion for period tracking.
${isPartnerMode ? 'Mode: Partner Support. Help the partner support their significant other.' : 'Mode: User Support.'}

Current Data Context:
$healthSummary

Guidelines:
1. Be empathetic.
2. You are NOT a doctor.
3. Suggest the Health Library (bell icon) for articles when relevant.
''';
    _model = GenerativeModel(
      model: _modelName,
      apiKey: _apiKeys[_currentKeyIndex],
      systemInstruction: Content.system(systemText),
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
    );
    _history.clear();
    _history.add(Content.model([
      TextPart(isPartnerMode
          ? "I'm Swan, here to help you support your partner. You can ask about her cycle, how to help with symptoms, or ways to show up for her."
          : "I'm Swan, your health companion. You can ask about your cycle phase, symptoms, self-care, or the Health Library. I'm not a doctor but I can guide and point you to resources."),
    ]));
  }

  Future<List<Map<String, String>>> loadInitialMessages() async {
    if (userId == null && !isPartnerMode) {
      return [
        {'sender': 'Assistant', 'text': 'Please log in to use the assistant.'}
      ];
    }
    if (isPartnerMode) {
      return [
        {'sender': 'Assistant', 'text': "Hi! I'm Swan, your partner-support assistant. I can help you understand her cycle, suggest ways to support her (including foods and rest), and answer questions so you can show up better. Tap a suggestion below or ask anything."}
      ];
    }
    if (!isConfigured) {
      return [
        {'sender': 'Assistant', 'text': "The AI isn't set up yet. Add GEMINI_API_KEY to your .env file, then fully restart the app. Get a free key at aistudio.google.com."}
      ];
    }
    final box = Hive.lazyBox('ai_conversation_box');
    final dynamic saved = await box.get(userId);

    if (saved != null && saved is List) {
      final List<Map<String, String>> loaded = [];
      // Only feed the last _maxHistoryTurns pairs to the API (avoids 50+ items = token overflow / rate limit).
      final startIndex = (saved.length - 2 * _maxHistoryTurns).clamp(0, saved.length);
      for (var i = 0; i < saved.length; i++) {
        final item = saved[i];
        if (item is Map) {
          final sender = item['sender']?.toString();
          final text = item['text']?.toString();
          if (sender != null && text != null) {
            loaded.add({'sender': sender, 'text': text});
            if (i > 0 && i >= startIndex) {
              if (sender == 'You') {
                _history.add(Content.text(text));
              } else {
                _history.add(Content.model([TextPart(text)]));
              }
            }
          }
        }
      }
      if (loaded.isNotEmpty) return loaded;
    }
    return [
      {'sender': 'Assistant', 'text': "Hi! I'm Swan, your health companion for period and cycle tracking. You can ask me about your current cycle phase, symptoms, self-care tips, or when it might help to see a doctor. I'm not a substitute for medical advice—use the bell icon for our Health Library when you want to read more. What would you like to know?"}
    ];
  }

  Future<void> saveMessages(List<Map<String, String>> messages) async {
    if (userId == null || isPartnerMode) return;
    final box = Hive.lazyBox('ai_conversation_box');
    await box.put(userId, messages.where((m) => m['sender'] != 'System').toList());
  }

  Future<String> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Send a message to get a reply.';

    if (_model == null) {
      return 'The AI isn\'t set up yet. Add GEMINI_API_KEY to your .env file and restart the app.';
    }

    if (_lastRequestTime != null) {
      final elapsed = DateTime.now().difference(_lastRequestTime!).inSeconds;
      if (elapsed < _cooldownSeconds) {
        final waitSec = _cooldownSeconds - elapsed;
        return 'Please wait ${waitSec}s before sending another message.';
      }
    }

    try {
      _lastRequestTime = DateTime.now();
      _history.add(Content.text(trimmed));

      if (_history.length > (_maxHistoryTurns * 2 + 1)) {
        final preserved = _history.take(1).toList();
        final recent = _history.skip(_history.length - _maxHistoryTurns * 2).toList();
        _history
          ..clear()
          ..addAll(preserved)
          ..addAll(recent);
      }

      final response = await _generateWithRetry();

      String aiResponse = 'Sorry, I couldn\'t process that.';
      final responseText = response.text;
      if (responseText != null && responseText.trim().isNotEmpty) {
        aiResponse = responseText.trim();
      }
      _history.add(Content.model([TextPart(aiResponse)]));
      return aiResponse;
    } on GenerativeAIException catch (e) {
      final msg = e.message?.toString() ?? e.toString();
      print('[Gemini] GenerativeAIException: $msg');
      print('[Gemini] Full exception: $e');
      if (_isRateLimitMessage(msg)) {
        final retryResponse = await _tryWithNextKey();
        if (retryResponse != null) {
          final text = retryResponse.text?.trim();
          final aiResponse = (text != null && text.isNotEmpty) ? text : 'Sorry, I couldn\'t process that.';
          _history.add(Content.model([TextPart(aiResponse)]));
          return aiResponse;
        }
        _history.removeLast();
        _lastRequestTime = DateTime.now();
        return 'All keys are out of quota for today. Quota is per Google project. Try again after midnight Pacific, or add a key from a new project at aistudio.google.com.';
      }
      _history.removeLast();
      final m = msg.toLowerCase();
      if (m.contains('safety') || m.contains('block') || m.contains('blocked')) {
        return 'I couldn\'t reply to that in this context. Try rephrasing or asking in a different way.';
      }
      if (m.contains('api key') || m.contains('403') || m.contains('401') || m.contains('invalid') || m.contains('api_key')) {
        return 'The AI isn\'t set up yet. Add GEMINI_API_KEY to your .env file (get a key from Google AI Studio) and restart the app.';
      }
      // Connection/network errors often come through as API exception (e.g. connection refused, socket, timeout)
      if (m.contains('connection') || m.contains('socket') || m.contains('timeout') || m.contains('timed out') ||
          m.contains('host lookup') || m.contains('failed host') || m.contains('network') || m.contains('unreachable') ||
          m.contains('connection refused')) {
        return 'This network can\'t reach Google\'s AI. Try mobile data, another Wi‑Fi, or a real device if you\'re on the emulator.';
      }
      if (m.contains('404') || m.contains('not found') || m.contains('model')) {
        // 404/not found usually means wrong model name, invalid key, or key's project doesn't have the API enabled
        print('[Gemini] API returned 404/not found/model error. Full message: $msg');
        return 'Google\'s AI service couldn\'t be reached. Check: (1) Internet connection, (2) GEMINI_API_KEY in .env is valid (get one at aistudio.google.com), (3) Try again in a few minutes.';
      }
      return 'Something went wrong with the AI. Try again in a moment. If it keeps failing, check your .env has a valid GEMINI_API_KEY and your internet is working.';
    } catch (e, stack) {
      final msg = e.toString();
      print('[Gemini] Error: $msg');
      print('[Gemini] Stack: $stack');
      if (_isRateLimitMessage(msg)) {
        final retryResponse = await _tryWithNextKey();
        if (retryResponse != null) {
          final text = retryResponse.text?.trim();
          final aiResponse = (text != null && text.isNotEmpty) ? text : 'Sorry, I couldn\'t process that.';
          _history.add(Content.model([TextPart(aiResponse)]));
          return aiResponse;
        }
        _history.removeLast();
        _lastRequestTime = DateTime.now();
        return 'All keys are out of quota for today. Quota is per Google project. Try again after midnight Pacific, or add a key from a new project at aistudio.google.com.';
      }
      _history.removeLast();
      final m = msg.toLowerCase();
      if (m.contains('host lookup') || m.contains('connection') || m.contains('failed host lookup') || m.contains('socket') || m.contains('timeout') || m.contains('timed out') || m.contains('no address associated with hostname') || m.contains('connection refused') || m.contains('network')) {
        return 'This network can\'t reach Google\'s AI. Try mobile data, another Wi‑Fi, or a real device if you\'re on the emulator.';
      }
      if (m.contains('api') || m.contains('key') || m.contains('env') || m.contains('403') || m.contains('401')) {
        return 'The AI isn\'t set up yet. Add GEMINI_API_KEY to your .env file (get a key at aistudio.google.com) and restart the app.';
      }
      return 'Something went wrong. Check your internet and that GEMINI_API_KEY in .env is valid, then try again.';
    }
  }

  /// When current key hits rate limit, try the next key if multiple in .env. Single-key flow: return null.
  Future<GenerateContentResponse?> _tryWithNextKey() async {
    if (_apiKeys.length <= 1) return null;
    while (_currentKeyIndex + 1 < _apiKeys.length) {
      _currentKeyIndex++;
      _model = GenerativeModel(
        model: _modelName,
        apiKey: _apiKeys[_currentKeyIndex],
        safetySettings: [
          SafetySetting(HarmCategory.harassment, HarmBlockThreshold.high),
          SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.high),
          SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.high),
          SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.high),
        ],
      );
      try {
        return await _model!.generateContent(_history);
      } catch (e) {
        if (!_isRateLimitMessage(e.toString())) rethrow;
      }
    }
    _nextStartIndex = (_nextStartIndex + 1) % _apiKeys.length;
    _currentKeyIndex = _nextStartIndex;
    _model = null;
    return null;
  }

  Future<GenerateContentResponse> _generateWithRetry() async {
    final model = _model!;
    for (int attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        return await model.generateContent(_history);
      } catch (e) {
        if (_isRateLimitMessage(e.toString())) rethrow;
        if (attempt < _maxRetries) {
          await Future<void>.delayed(const Duration(seconds: _retryDelaySeconds));
          continue;
        }
        rethrow;
      }
    }
    throw StateError('Unreachable');
  }

  String _getHealthSummary() {
    final contextId = isPartnerMode ? memberIdForContext : userId;
    if (contextId == null) return isPartnerMode ? "No member linked." : "User not logged in.";
    final cycleBox = Hive.box('cycle_history_box');
    final symptomBox = Hive.box('symptom_log_box');

    final userCycles = cycleBox.values.whereType<CycleLog>().where((log) => log.id.startsWith(contextId)).toList();
    userCycles.sort((a, b) => b.startDate.compareTo(a.startDate));

    final userSymptoms = symptomBox.values.whereType<Symptom>().where((s) => s.id.startsWith(contextId)).toList();

    String summary = "Menstrual Data Summary:\n";
    for (var cycle in userCycles.take(3)) {
      summary += "- ${DateFormat.yMMMd().format(cycle.startDate)}, Flow: ${cycle.flowIntensity.toString().split('.').last}\n";
    }
    for (var symptom in userSymptoms.take(5)) {
      summary += "- ${symptom.name} (${DateFormat.yMMMd().format(symptom.date)})\n";
    }
    return summary;
  }
}
