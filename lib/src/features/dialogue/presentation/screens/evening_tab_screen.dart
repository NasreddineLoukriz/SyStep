import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/domain/entities/dialogue_message.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/core/widgets/cloud_handoff_card.dart';
import 'package:systep/src/core/widgets/dialogue_bubble.dart';
import 'package:systep/src/core/widgets/input_field.dart';
import 'package:systep/src/features/dialogue/logic/dialogue_pipeline.dart';
import 'package:systep/src/features/habits/presentation/widgets/action_review_sheet.dart';

class EveningTabScreen extends StatefulWidget {
  /// [pipeline] is optional and only meant for tests; by default the
  /// registered [DialoguePipeline] is used.
  const EveningTabScreen({super.key, this.pipeline});

  final DialoguePipeline? pipeline;

  @override
  State<EveningTabScreen> createState() => _EveningTabScreenState();
}

class _EveningTabScreenState extends State<EveningTabScreen> {
  late TextEditingController _controller;
  final List<Map<String, dynamic>> _messages = [];

  /// Conversation history sent to the engine. Holds REDACTED content only.
  final List<DialogueMessage> _redactedHistory = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  DialoguePipeline get _pipeline =>
      widget.pipeline ?? getIt<DialoguePipeline>();

  List<String> _quickExamples(BuildContext context) {
    // JSON arrays are intentionally not exposed through text(); use the
    // localized defaults below until a richer plural/list API is needed.
    return context.l10n.locale.languageCode == 'en'
        ? const [
            'I did nothing today',
            'I called someone I care about',
            'I took a quiet moment for myself',
            'I drank a glass of water',
            'I smiled at someone on my way',
          ]
        : const [
            'لم أفعل شيئاً اليوم',
            'اتصلت بشخص يهمني',
            'أخذت لحظة هدوء لنفسي',
            'شربت كوب ماء اليوم',
            'ابتسمت لشخص في طريقي',
          ];
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final userMessage = _controller.text.trim();
    if (userMessage.isEmpty || _isLoading) return;

    late final int userMessageIndex;
    setState(() {
      _messages.add({
        'role': 'user',
        'content': userMessage,
        // The visible user bubble is local. The handoff card below it shows
        // the redacted copy only after it is safe to display.
        'isRedacted': 'true',
        'cloudState': 'processing',
      });
      userMessageIndex = _messages.length - 1;
      _controller.clear();
      _isLoading = true;
    });
    _scrollToBottom();

    // Raw text -> local redaction -> engine (redacted text only).
    final result = await _pipeline.send(
      userMessage,
      List<DialogueMessage>.unmodifiable(_redactedHistory),
    );
    if (!mounted) return;

    String? reviewReflectionId;
    DateTime? reviewReflectedAt;
    setState(() {
      switch (result) {
        case PipelineReply(
          :final reply,
          :final redactedText,
          :final displayText,
          :final displayMetadata,
          :final saved,
          :final provenance,
        ):
          _messages[userMessageIndex]
            ..['cloudState'] = 'sent'
            ..['cloudText'] = redactedText;
          _redactedHistory
            ..add(
              DialogueMessage(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                role: 'user',
                content: redactedText,
                timestamp: DateTime.now(),
              ),
            )
            ..add(reply);
          // The history keeps the tokenized reply; the screen shows the reply
          // with names and numbers restored locally.
          _messages.add({
            'role': 'assistant',
            'content': displayText,
            'isRedacted': 'false',
            'actions': _actionString(displayMetadata),
            'reflection': _metadataText(displayMetadata, 'reflection'),
            'impact': _metadataText(displayMetadata, 'impact'),
            'question': _metadataText(displayMetadata, 'question'),
          });
          if (!saved) {
            _notifySaveFailed();
          } else if (provenance != null) {
            reviewReflectionId = provenance.sessionId;
            reviewReflectedAt = provenance.recordedAt;
          }
        case PipelineCrisis(:final redactedText, :final localNotice):
          _messages[userMessageIndex]
            ..['cloudState'] = 'notSent'
            ..['cloudText'] = redactedText;
          _messages.add({
            'role': 'assistant',
            'content': localNotice,
            'isRedacted': 'false',
          });
        case PipelineFailure(:final redactedText):
          _messages[userMessageIndex]
            ..['cloudState'] = 'notSent'
            ..['cloudText'] = redactedText ?? '';
          _messages.add({
            'role': 'assistant',
            'content': DialoguePipeline.failureNotice,
            'isRedacted': 'false',
          });
      }
      _isLoading = false;
    });
    _scrollToBottom();

    if (reviewReflectionId != null && reviewReflectedAt != null && mounted) {
      await ActionReviewSheet.present(
        context,
        reflectionId: reviewReflectionId!,
        reflection: userMessage,
        reflectedAt: reviewReflectedAt!,
      );
    }
  }

  String _actionString(Map<String, dynamic> metadata) {
    final actions = metadata['detectedActions'];
    if (actions is! List) return '';
    return actions.whereType<String>().join('\u001F');
  }

  String _metadataText(Map<String, dynamic> metadata, String key) {
    final value = metadata[key];
    return value is String ? value : '';
  }

  List<String> _actions(Map<String, dynamic> message) {
    final value = message['actions'];
    if (value is! String || value.isEmpty) return const [];
    return value
        .split('\u001F')
        .where((String action) => action.isNotEmpty)
        .toList(growable: false);
  }

  CloudHandoffState _handoffState(Map<String, dynamic> message) {
    return switch (message['cloudState']) {
      'sent' => CloudHandoffState.sent,
      'notSent' => CloudHandoffState.notSent,
      _ => CloudHandoffState.processing,
    };
  }

  void _notifySaveFailed() {
    // Runs inside setState; show the message after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.text('evening.save_failed')),
          duration: const Duration(seconds: 3),
        ),
      );
    });
  }

  void _sendQuickExample(String example) {
    _controller.text = example;
    _sendMessage();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final textDirection = Directionality.of(context);

    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                bottom: BorderSide(color: colors.divider, width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              textDirection: textDirection,
              children: [
                Text(
                  l10n.text('evening.title'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
          ),
          // Messages or Empty State
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState(context, colors, textDirection)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                colors.primary,
                              ),
                            ),
                          ),
                        );
                      }
                      final message = _messages[index];
                      final isUser = message['role'] == 'user';
                      return Column(
                        children: [
                          DialogueBubble(
                            role: message['role']!,
                            message: message['content']!,
                            isRedacted: message['isRedacted'] == 'true',
                            detectedActions: _actions(message),
                            reflection: message['reflection'] as String?,
                            impact: message['impact'] as String?,
                            question: message['question'] as String?,
                          ),
                          if (isUser)
                            CloudHandoffCard(
                              state: _handoffState(message),
                              redactedText: message['cloudText'],
                            ),
                        ],
                      );
                    },
                  ),
          ),
          // Input field
          InputField(
            controller: _controller,
            onSend: _sendMessage,
            onVoicePressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.text('evening.voice_soon')),
                  duration: const Duration(milliseconds: 1500),
                ),
              );
            },
            hintText: l10n.text('evening.hint'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    AppColors colors,
    TextDirection textDirection,
  ) {
    // The empty reflection should feel intentionally calm on desktop, not like
    // missing content at the top of a large blank canvas.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                textDirection: textDirection,
                children: [
                  Icon(Icons.nightlight_round, color: colors.primary, size: 36),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.text('evening.prompt'),
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.text('evening.empty_intro'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  Text(
                    context.l10n.text('evening.examples'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    textDirection: textDirection,
                    children: [
                      for (final example in _quickExamples(context))
                        ActionChip(
                          label: Text(example),
                          onPressed: _isLoading
                              ? null
                              : () => _sendQuickExample(example),
                          backgroundColor: colors.primaryContainer.withValues(
                            alpha: 0.2,
                          ),
                          labelStyle: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.primary),
                          side: BorderSide(
                            color: colors.primary.withValues(alpha: 0.3),
                          ),
                          shape: const StadiumBorder(),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
