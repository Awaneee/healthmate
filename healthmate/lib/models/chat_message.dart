enum MessageSender { user, bot }

enum MessageType { text, quickReplies, emergency, checkIn }

enum CheckInStatus { pending, submitted, skipped }

class CheckInOption {
  final String label;
  final String value;
  const CheckInOption({required this.label, required this.value});

  factory CheckInOption.fromJson(Map<String, dynamic> j) =>
      CheckInOption(label: j['label'] as String, value: j['value'] as String);
}

class CheckInQuestion {
  final String field;
  final String prompt;
  final String? helperText;
  final String inputType; // 'chips' | 'text'
  final List<CheckInOption> options;
  final bool required;
  final bool allowSkip;

  const CheckInQuestion({
    required this.field,
    required this.prompt,
    this.helperText,
    required this.inputType,
    required this.options,
    required this.required,
    required this.allowSkip,
  });

  factory CheckInQuestion.fromJson(Map<String, dynamic> j) => CheckInQuestion(
        field: j['field'] as String,
        prompt: j['prompt'] as String,
        helperText: j['helperText'] as String?,
        inputType: j['inputType'] as String,
        options: (j['options'] as List<dynamic>? ?? [])
            .map((o) => CheckInOption.fromJson(o as Map<String, dynamic>))
            .toList(),
        required: j['required'] as bool? ?? false,
        allowSkip: j['allowSkip'] as bool? ?? true,
      );
}

class CheckInRequest {
  final String requestId;
  final String substance;
  final List<CheckInQuestion> questions;
  final String reason;
  final String createdAt;

  const CheckInRequest({
    required this.requestId,
    required this.substance,
    required this.questions,
    required this.reason,
    required this.createdAt,
  });

  factory CheckInRequest.fromJson(Map<String, dynamic> j) => CheckInRequest(
        requestId: j['requestId'] as String,
        substance: j['substance'] as String,
        questions: (j['questions'] as List<dynamic>)
            .map((q) => CheckInQuestion.fromJson(q as Map<String, dynamic>))
            .toList(),
        reason: j['reason'] as String,
        createdAt: j['createdAt'] as String,
      );
}

class ChatMessage {
  final String id;
  final String content;
  final MessageSender sender;
  final MessageType type;
  final DateTime timestamp;
  final List<String>? quickReplies;
  final CheckInRequest? checkInRequest;
  final CheckInStatus? checkInStatus;

  const ChatMessage({
    required this.id,
    required this.content,
    required this.sender,
    this.type = MessageType.text,
    required this.timestamp,
    this.quickReplies,
    this.checkInRequest,
    this.checkInStatus,
  });

  ChatMessage copyWith({
    String? id,
    String? content,
    MessageSender? sender,
    MessageType? type,
    DateTime? timestamp,
    List<String>? quickReplies,
    CheckInRequest? checkInRequest,
    CheckInStatus? checkInStatus,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      content: content ?? this.content,
      sender: sender ?? this.sender,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      quickReplies: quickReplies ?? this.quickReplies,
      checkInRequest: checkInRequest ?? this.checkInRequest,
      checkInStatus: checkInStatus ?? this.checkInStatus,
    );
  }
}
