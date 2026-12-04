import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/chatbot_provider.dart';
import '../../models/chat_message.dart';
import 'subjective_checkin_card.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _textCtrl = TextEditingController();
  final _inputFocus = FocusNode();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _textCtrl.dispose();
    _inputFocus.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    // Keep the draft while a reply is pending instead of silently dropping it.
    if (context.read<ChatbotProvider>().isTyping) return;
    _textCtrl.clear();
    context.read<ChatbotProvider>().sendMessage(text.trim());
    // Keep the cursor in the message box so the person can keep typing.
    _inputFocus.requestFocus();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 200,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChatbotProvider>();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle),
            child: const Icon(Icons.favorite_rounded,
                color: AppTheme.primary, size: 20),
          ),
          const SizedBox(width: 10),
          const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HealthMate Support',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                Text('Here for you, always',
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary)),
              ]),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Consumer<ChatbotProvider>(
              builder: (_, p, __) => Chip(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  p.isUsingMock ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
                  size: 14,
                  color: p.isUsingMock ? Colors.orange : Colors.green,
                ),
                label: Text(
                  p.isUsingMock ? 'Offline mode' : 'AI connected',
                  style: const TextStyle(fontSize: 11),
                ),
                backgroundColor: p.isUsingMock
                    ? Colors.orange.withValues(alpha: 0.1)
                    : Colors.green.withValues(alpha: 0.1),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<ChatbotProvider>().reset(),
            tooltip: 'Reset conversation',
          ),
        ],
      ),
      body: Column(
        children: [
          _DisclaimerBar(),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: provider.messages.length +
                  (provider.isTyping ? 1 : 0),
              itemBuilder: (_, i) {
                if (provider.isTyping && i == provider.messages.length) {
                  return _TypingBubble();
                }
                final msg = provider.messages[i];
                return _MessageBubble(
                  message: msg,
                  onQuickReply: (reply) => _send(reply),
                );
              },
            ),
          ),
          _InputBar(
            controller: _textCtrl,
            focusNode: _inputFocus,
            onSend: _send,
            isTyping: provider.isTyping,
          ),
        ],
      ),
    );
  }
}

class _DisclaimerBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: AppTheme.primary.withValues(alpha: 0.05),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded,
            size: 14, color: AppTheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'This support tool is not a substitute for professional care. In an emergency, call emergency services.',
            style: const TextStyle(fontSize: 11, color: AppTheme.primary),
          ),
        ),
      ]),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final ValueChanged<String> onQuickReply;

  const _MessageBubble(
      {required this.message, required this.onQuickReply});

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == MessageSender.user;
    final isEmergency = message.type == MessageType.emergency;
    final isCheckIn = message.type == MessageType.checkIn;

    return Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (isEmergency)
          _EmergencyCard(message: message)
        else
          Container(
            margin: EdgeInsets.only(
              top: 4,
              bottom: 4,
              left: isUser ? 60 : 0,
              right: isUser ? 0 : 60,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isUser ? AppTheme.primary : AppTheme.cardBg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 16),
              ),
              border: isUser ? null : Border.all(color: AppTheme.divider),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Text(
              message.content,
              style: TextStyle(
                fontSize: 14,
                color: isUser ? Colors.white : AppTheme.textPrimary,
                height: 1.4,
              ),
            ),
          ),

        // Inline check-in card (shown below the bot message bubble)
        if (isCheckIn &&
            message.checkInRequest != null &&
            message.checkInStatus == CheckInStatus.pending)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: SubjectiveCheckInCard(
              messageId: message.id,
              request: message.checkInRequest!,
            ),
          )
        else if (isCheckIn && message.checkInStatus != null &&
            message.checkInStatus != CheckInStatus.pending)
          _CheckInStatusBadge(status: message.checkInStatus!),

        if (message.quickReplies != null &&
            message.quickReplies!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: message.quickReplies!
                  .map((reply) => GestureDetector(
                        onTap: () => onQuickReply(reply),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color:
                                    AppTheme.primary.withValues(alpha: 0.3)),
                          ),
                          child: Text(reply,
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w500)),
                        ),
                      ))
                  .toList(),
            ),
          ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _EmergencyCard extends StatelessWidget {
  final ChatMessage message;
  const _EmergencyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.emergency_rounded,
              color: AppTheme.error, size: 18),
          const SizedBox(width: 8),
          const Text('Emergency Support',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.error,
                  fontSize: 15)),
        ]),
        const SizedBox(height: 8),
        Text(message.content,
            style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimary,
                height: 1.5)),
        const SizedBox(height: 12),
        Text(emergencyDisclaimer,
            style: const TextStyle(
                fontSize: 12,
                color: AppTheme.error,
                fontStyle: FontStyle.italic)),
      ]),
    );
  }
}

class _CheckInStatusBadge extends StatelessWidget {
  final CheckInStatus status;
  const _CheckInStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final isSubmitted = status == CheckInStatus.submitted;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          isSubmitted
              ? Icons.check_circle_outline_rounded
              : Icons.skip_next_rounded,
          size: 14,
          color: AppTheme.textSecondary,
        ),
        const SizedBox(width: 4),
        Text(
          isSubmitted ? 'Check-in submitted' : 'Check-in skipped',
          style:
              const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ]),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'HealthMate is typing',
      liveRegion: true,
      child: _buildBubble(context),
    );
  }

  Widget _buildBubble(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 4, bottom: 8),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _Dot(delay: 0),
          const SizedBox(width: 4),
          _Dot(delay: 200),
          const SizedBox(width: 4),
          _Dot(delay: 400),
        ]),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _anim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
              color: AppTheme.primary, shape: BoxShape.circle)),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSend;
  final bool isTyping;

  const _InputBar(
      {required this.controller,
      required this.focusNode,
      required this.onSend,
      required this.isTyping});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          left: 16,
          right: 8,
          top: 8,
          bottom: MediaQuery.of(context).viewInsets.bottom + 8),
      decoration: const BoxDecoration(
        color: AppTheme.cardBg,
        border: Border(top: BorderSide(color: AppTheme.divider)),
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            maxLines: 3,
            minLines: 1,
            textInputAction: TextInputAction.send,
            onSubmitted: onSend,
            decoration: InputDecoration(
              hintText: 'Type a message...',
              filled: true,
              fillColor: AppTheme.surface,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
        const SizedBox(width: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          child: IconButton(
            tooltip: 'Send',
            onPressed:
                isTyping ? null : () => onSend(controller.text),
            icon: const Icon(Icons.send_rounded),
            color: AppTheme.primary,
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
            ),
          ),
        ),
      ]),
    );
  }
}
