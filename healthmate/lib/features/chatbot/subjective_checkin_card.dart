import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/chat_message.dart';
import '../../providers/chatbot_provider.dart';

class SubjectiveCheckInCard extends StatefulWidget {
  final String messageId;
  final CheckInRequest request;

  const SubjectiveCheckInCard({
    super.key,
    required this.messageId,
    required this.request,
  });

  @override
  State<SubjectiveCheckInCard> createState() => _SubjectiveCheckInCardState();
}

class _SubjectiveCheckInCardState extends State<SubjectiveCheckInCard> {
  final Map<String, dynamic> _answers = {};
  final Map<String, TextEditingController> _textControllers = {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    for (final q in widget.request.questions) {
      if (q.inputType == 'text') {
        _textControllers[q.field] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    // Collect text-field answers
    for (final entry in _textControllers.entries) {
      final val = entry.value.text.trim();
      if (val.isNotEmpty) _answers[entry.key] = val;
    }

    setState(() => _submitting = true);
    await context
        .read<ChatbotProvider>()
        .submitCheckIn(widget.messageId, widget.request, Map.from(_answers));
  }

  Future<void> _skip() async {
    setState(() => _submitting = true);
    await context
        .read<ChatbotProvider>()
        .skipCheckIn(widget.messageId, widget.request);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.07),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              const Icon(Icons.tune_rounded,
                  color: AppTheme.primary, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Quick Check-In',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.primary),
                ),
              ),
            ]),
          ),

          // Graph reasons are often internal codes (snake_case); only show prose.
          if (widget.request.reason.contains(' '))
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                widget.request.reason,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.4),
              ),
            ),

          // Questions
          ...widget.request.questions.map((q) => _QuestionBlock(
                question: q,
                selectedValue: _answers[q.field],
                textController: _textControllers[q.field],
                onChipSelected: (val) =>
                    setState(() => _answers[q.field] = val),
              )),

          // Actions
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting ? null : _skip,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    side: const BorderSide(color: AppTheme.divider),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Skip'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Submit'),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _QuestionBlock extends StatelessWidget {
  final CheckInQuestion question;
  final dynamic selectedValue;
  final TextEditingController? textController;
  final ValueChanged<String> onChipSelected;

  const _QuestionBlock({
    required this.question,
    required this.selectedValue,
    required this.textController,
    required this.onChipSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.prompt,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary),
          ),
          if (question.helperText != null && question.helperText!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                question.helperText!,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary),
              ),
            ),
          const SizedBox(height: 8),
          if (question.inputType == 'chips')
            _ChipGroup(
              options: question.options,
              selected: selectedValue as String?,
              onSelected: onChipSelected,
            )
          else
            TextField(
              controller: textController,
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Type your answer...',
                hintStyle: const TextStyle(fontSize: 13),
                filled: true,
                fillColor: AppTheme.surface,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppTheme.divider)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppTheme.divider)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppTheme.primary)),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipGroup extends StatelessWidget {
  final List<CheckInOption> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  const _ChipGroup({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: options.map((opt) {
        final isSelected = opt.value == selected;
        return ChoiceChip(
          label: Text(opt.label,
              style: TextStyle(
                  fontSize: 12,
                  color:
                      isSelected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: isSelected
                      ? FontWeight.w600
                      : FontWeight.normal)),
          selected: isSelected,
          onSelected: (_) => onSelected(opt.value),
          selectedColor: AppTheme.primary,
          backgroundColor: AppTheme.surface,
          side: BorderSide(
              color: isSelected
                  ? AppTheme.primary
                  : AppTheme.divider),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          showCheckmark: false,
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        );
      }).toList(),
    );
  }
}
