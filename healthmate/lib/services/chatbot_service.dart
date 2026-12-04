import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import '../core/constants/app_constants.dart';

abstract class ChatbotService {
  Future<ChatMessage> sendMessage(
    String message, {
    Map<String, dynamic>? checkInResponse,
    String? clientMetaSource,
  });

  List<String> get initialQuickReplies;
  ChatMessage get welcomeMessage;
}

// ---------------------------------------------------------------------------
// Real implementation — calls LangGraph server directly (port 2024)
// ---------------------------------------------------------------------------

class DadChatbotService implements ChatbotService {
  String? _threadId;
  int _msgCounter = 0;

  void resetThread() => _threadId = null;

  String _nextId() => 'msg_${++_msgCounter}';

  @override
  List<String> get initialQuickReplies => [
        "I'm having a craving",
        "I'm stressed",
        "I feel like using",
        "Help me calm down",
        "I need a distraction",
        "I want to talk to someone",
      ];

  @override
  ChatMessage get welcomeMessage => ChatMessage(
        id: _nextId(),
        content: "I'm here with you. What's happening right now?",
        sender: MessageSender.bot,
        type: MessageType.quickReplies,
        timestamp: DateTime.now(),
        quickReplies: initialQuickReplies,
      );

  @override
  Future<ChatMessage> sendMessage(
    String message, {
    Map<String, dynamic>? checkInResponse,
    String? clientMetaSource,
  }) async {
    try {
      // Create a thread on first message or if previous creation yielded empty.
      if (_threadId == null || _threadId!.isEmpty) {
        _threadId = await _createThread();
      }

      final input = <String, dynamic>{
        'query': message,
        'checkInResponse': checkInResponse,
        'clientMeta': {
          'source': clientMetaSource ??
              (checkInResponse != null ? 'micro_checkin' : 'chat_input'),
        },
      };

      final response = await http.post(
        Uri.parse(
            '$langGraphBaseUrl/threads/$_threadId/runs/wait'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'assistant_id': langGraphAssistantId,
          'input': input,
        }),
      );

      if (response.statusCode != 200) {
        return _errorMessage('Sorry, I encountered an issue. Please try again.');
      }

      final body = _tryDecodeJson(response.body);
      if (body == null) {
        return _errorMessage("I'm here for you. Could you tell me a bit more?");
      }

      return _parseGraphState(body);
    } catch (_) {
      return _errorMessage('Could not reach the support server. Please check your connection.');
    }
  }

  // POST /threads → returns { thread_id: "..." }
  Future<String> _createThread() async {
    final response = await http.post(
      Uri.parse('$langGraphBaseUrl/threads'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({}),
    );
    final body = _tryDecodeJson(response.body);
    return body?['thread_id'] as String? ?? '';
  }

  // The runs/wait response IS the full graph state object.
  // Pull out finalResponse, uiAction, and documents directly.
  ChatMessage _parseGraphState(Map<String, dynamic> state) {
    // Bubbles render plain text, so drop Markdown emphasis markers.
    final finalContent = (state['finalResponse'] as String? ?? '').replaceAll('**', '');

    CheckInRequest? checkInRequest;
    final uiAction = state['uiAction'];
    if (uiAction is Map<String, dynamic> &&
        uiAction['type'] == 'subjective_checkin' &&
        uiAction['request'] is Map<String, dynamic>) {
      checkInRequest = CheckInRequest.fromJson(
          uiAction['request'] as Map<String, dynamic>);
    }

    if (finalContent.isEmpty) {
      return _errorMessage("I'm here for you. Could you tell me a bit more?");
    }

    final quickReplies = (state['quickReplies'] as List<dynamic>?)?.whereType<String>().toList();
    const emergencyCategories = {'self_harm_or_immediate_danger', 'possible_medical_emergency'};
    final isEmergency = state['messageType'] == 'emergency' ||
        emergencyCategories.contains(state['safetyCategory']);

    return ChatMessage(
      id: _nextId(),
      content: finalContent,
      sender: MessageSender.bot,
      type: checkInRequest != null
          ? MessageType.checkIn
          : isEmergency
              ? MessageType.emergency
              : (quickReplies?.isNotEmpty ?? false)
                  ? MessageType.quickReplies
                  : MessageType.text,
      timestamp: DateTime.now(),
      quickReplies: quickReplies,
      checkInRequest: checkInRequest,
      checkInStatus: checkInRequest != null ? CheckInStatus.pending : null,
    );
  }

  ChatMessage _errorMessage(String content) => ChatMessage(
        id: _nextId(),
        content: content,
        sender: MessageSender.bot,
        type: MessageType.text,
        timestamp: DateTime.now(),
      );

  Map<String, dynamic>? _tryDecodeJson(String s) {
    try {
      final decoded = jsonDecode(s);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}

// ---------------------------------------------------------------------------
// Mock implementation — kept for offline/demo use
// ---------------------------------------------------------------------------

class MockChatbotService implements ChatbotService {
  int _messageCounter = 0;

  String _nextId() => 'msg_${++_messageCounter}';

  @override
  ChatMessage get welcomeMessage => ChatMessage(
        id: _nextId(),
        content: "I'm here with you. What's happening right now?",
        sender: MessageSender.bot,
        type: MessageType.quickReplies,
        timestamp: DateTime.now(),
        quickReplies: initialQuickReplies,
      );

  @override
  List<String> get initialQuickReplies => [
        "I'm having a craving",
        "I'm stressed",
        "I feel like using",
        "Help me calm down",
        "I need a distraction",
        "I want to talk to someone",
      ];

  @override
  Future<ChatMessage> sendMessage(
    String userMessage, {
    Map<String, dynamic>? checkInResponse,
    String? clientMetaSource,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final lower = userMessage.toLowerCase();

    if (_isEmergency(lower)) {
      return ChatMessage(
        id: _nextId(),
        content:
            '⚠️ It sounds like you may be in a serious situation. Please reach out to emergency services or a crisis line immediately. Your safety is the most important thing right now.',
        sender: MessageSender.bot,
        type: MessageType.emergency,
        timestamp: DateTime.now(),
        quickReplies: [
          'Call emergency services',
          'Contact my support person',
          'I am safe now'
        ],
      );
    }

    if (_contains(lower, ['craving', 'urge', 'want to use', 'feel like using'])) {
      return ChatMessage(
        id: _nextId(),
        content:
            "Thank you for telling me. Let's take this one step at a time. Are you somewhere safe right now?",
        sender: MessageSender.bot,
        type: MessageType.quickReplies,
        timestamp: DateTime.now(),
        quickReplies: [
          "Yes, I'm safe",
          "No, I'm not safe",
          "I'm not sure"
        ],
      );
    }

    if (_contains(lower, ['stress', 'stressed', 'anxious', 'anxiety', 'overwhelmed'])) {
      return ChatMessage(
        id: _nextId(),
        content:
            "Stress is one of the most common triggers. Can you tell me a bit more about what's causing the stress?",
        sender: MessageSender.bot,
        type: MessageType.quickReplies,
        timestamp: DateTime.now(),
        quickReplies: [
          'Work / study pressure',
          'Relationship issues',
          'Financial worries',
          'Just general anxiety'
        ],
      );
    }

    return ChatMessage(
      id: _nextId(),
      content:
          "Thank you for sharing that with me. I'm here and I'm listening. What would feel most helpful right now?",
      sender: MessageSender.bot,
      type: MessageType.quickReplies,
      timestamp: DateTime.now(),
      quickReplies: [
        'Help me calm down',
        'I need a distraction',
        'Talk to someone',
        'I feel okay now'
      ],
    );
  }

  bool _contains(String text, List<String> keywords) =>
      keywords.any((k) => text.contains(k));

  bool _isEmergency(String text) {
    const emergencyKeywords = [
      'overdose',
      'suicide',
      'self-harm',
      'kill myself',
      'end my life',
      'not safe',
      "i'm not safe",
      'danger',
      'hurt myself',
      'hurt someone',
    ];
    return emergencyKeywords.any((k) => text.contains(k));
  }
}

// ---------------------------------------------------------------------------
// Smart implementation — tries LangGraph, falls back to mock on failure
// ---------------------------------------------------------------------------

class SmartChatbotService implements ChatbotService {
  final DadChatbotService _real = DadChatbotService();
  final MockChatbotService _mock = MockChatbotService();

  bool lastUsedMock = false;

  void reset() {
    _real.resetThread();
    lastUsedMock = false;
  }

  @override
  List<String> get initialQuickReplies => _real.initialQuickReplies;

  @override
  ChatMessage get welcomeMessage => _real.welcomeMessage;

  @override
  Future<ChatMessage> sendMessage(
    String message, {
    Map<String, dynamic>? checkInResponse,
    String? clientMetaSource,
  }) async {
    final response = await _real.sendMessage(
      message,
      checkInResponse: checkInResponse,
      clientMetaSource: clientMetaSource,
    );
    // Fall back to mock for known error strings
    if (response.content.startsWith('Could not reach') ||
        response.content.startsWith('Sorry, I encountered')) {
      lastUsedMock = true;
      return _mock.sendMessage(
        message.isNotEmpty ? message : 'hello',
        checkInResponse: checkInResponse,
        clientMetaSource: clientMetaSource,
      );
    }
    lastUsedMock = false;
    return response;
  }
}
