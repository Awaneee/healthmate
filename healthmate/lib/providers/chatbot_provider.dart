import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
import '../services/chatbot_service.dart';

class ChatbotProvider extends ChangeNotifier {
  final ChatbotService _service;

  ChatbotProvider(this._service) {
    _messages.add(_service.welcomeMessage);
  }

  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isTyping => _isTyping;
  List<String> get initialQuickReplies => _service.initialQuickReplies;
  bool get isUsingMock {
    final s = _service;
    return s is SmartChatbotService && s.lastUsedMock;
  }

  Future<void> sendMessage(String text) async {
    // One request at a time: a second send while the bot is replying would
    // race the first on the same conversation thread.
    if (_isTyping) return;
    _addUserMessage(text);
    _isTyping = true;
    notifyListeners();

    final response = await _service.sendMessage(text);
    _messages.add(response);
    _isTyping = false;
    notifyListeners();
  }

  Future<void> submitCheckIn(
    String checkInMessageId,
    CheckInRequest request,
    Map<String, dynamic> answers,
  ) async {
    _markCheckIn(checkInMessageId, CheckInStatus.submitted);
    _isTyping = true;
    notifyListeners();

    final checkInResponse = {
      'requestId': request.requestId,
      'answers': answers,
      'skippedFields': <String>[],
      'submittedAt': DateTime.now().toIso8601String(),
    };

    final response = await _service.sendMessage(
      '',
      checkInResponse: checkInResponse,
      clientMetaSource: 'micro_checkin',
    );
    _messages.add(response);
    _isTyping = false;
    notifyListeners();
  }

  Future<void> skipCheckIn(
    String checkInMessageId,
    CheckInRequest request,
  ) async {
    _markCheckIn(checkInMessageId, CheckInStatus.skipped);
    _isTyping = true;
    notifyListeners();

    final checkInResponse = {
      'requestId': request.requestId,
      'answers': <String, dynamic>{},
      'skippedFields': ['all'],
      'submittedAt': DateTime.now().toIso8601String(),
    };

    final response = await _service.sendMessage(
      '',
      checkInResponse: checkInResponse,
      clientMetaSource: 'skip_action',
    );
    _messages.add(response);
    _isTyping = false;
    notifyListeners();
  }

  void reset() {
    if (_service is SmartChatbotService) (_service as SmartChatbotService).reset();
    _messages.clear();
    _messages.add(_service.welcomeMessage);
    notifyListeners();
  }

  void _addUserMessage(String text) {
    _messages.add(ChatMessage(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      content: text,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
    ));
  }

  void _markCheckIn(String messageId, CheckInStatus status) {
    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    _messages[idx] = _messages[idx].copyWith(checkInStatus: status);
  }
}
