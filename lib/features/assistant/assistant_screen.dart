import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../core/api/api_client.dart';
import '../../core/models/assistant_message.dart';
import '../../core/providers/api_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/glass_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_text_field.dart';

/// Voice locales offered for dictating a request — English and Urdu cover
/// the languages workshop staff are most likely to speak the request in.
/// Device speech recognition (not Gemini) does the actual transcription;
/// the resulting text goes through the same /assistant/chat call as typing.
const _voiceLocales = {'en-US': 'EN', 'ur-PK': 'UR'};

/// Gemini-powered assistant chat — only reachable when the current
/// company's AIAssistantEnabled flag is true (see more_screen.dart). Talks
/// to POST /assistant/chat, which runs the user's request through Gemini's
/// tool-calling against the same services.* the rest of the app uses.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [
    ChatMessage(
      role: ChatRole.assistant,
      text: "Hi! I can create customers, add vehicles, write up estimates or invoices, and record payments — just tell me what you need, e.g. \"create customer Ahmed Khan, phone 03001234567, with a car plate ABC-123\".",
    ),
  ];
  bool _sending = false;

  final _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _listening = false;
  String _voiceLocale = 'en-US';
  // Text already in the field when the current listen session started —
  // new speech is appended after this rather than overwriting it, so
  // re-tapping the mic (after a pause auto-stopped it) continues the
  // dictation instead of wiping what was already captured.
  String _voiceBaseText = '';

  bool get _isUrdu => _voiceLocale == 'ur-PK';

  /// Tiny inline localization for this screen's own voice-input UI text —
  /// tied to the existing EN/UR voice locale toggle rather than a separate
  /// setting, since Urdu dictation already implies the user may want the
  /// surrounding hints in Urdu too.
  String _t(String en, String ur) => _isUrdu ? ur : en;

  @override
  void initState() {
    super.initState();
    _speech.initialize(
      onError: (error) {
        if (!mounted) return;
        setState(() => _listening = false);
        // "error_no_match"/"error_speech_timeout" just mean nothing was heard —
        // not worth alarming the user over; anything else gets a toast.
        if (error.errorMsg != 'error_no_match' && error.errorMsg != 'error_speech_timeout') {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Voice input error: ${error.errorMsg}')));
        }
      },
      onStatus: (status) {
        // Covers the recognizer stopping on its own (silence/timeout) without
        // a final result ever firing — without this the mic button could get
        // stuck showing "listening" indefinitely.
        if (!mounted) return;
        if ((status == 'notListening' || status == 'done') && _listening) {
          setState(() => _listening = false);
        }
      },
    ).then((available) {
      if (mounted) setState(() => _speechAvailable = available);
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleListen() async {
    if (!_speechAvailable) return;
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    // Capture whatever's already in the field (typed, or left over from an
    // earlier listen session) so this session appends instead of replacing.
    _voiceBaseText = _inputController.text.trim();
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        final heard = result.recognizedWords;
        _inputController.text = _voiceBaseText.isEmpty ? heard : (heard.isEmpty ? _voiceBaseText : '$_voiceBaseText $heard');
        _inputController.selection = TextSelection.collapsed(offset: _inputController.text.length);
        // Only update the listening indicator here — never auto-send.
        // Sending is always an explicit tap, per the user's own request:
        // recording should keep going through normal pauses and only stop
        // on Send or a genuinely long silence (handled by pauseFor below).
        if (result.finalResult) setState(() => _listening = false);
      },
      listenOptions: stt.SpeechListenOptions(
        localeId: _voiceLocale,
        cancelOnError: true,
        listenMode: stt.ListenMode.dictation,
        pauseFor: const Duration(seconds: 10),
        listenFor: const Duration(minutes: 3),
      ),
    );
  }

  /// Last ~10 non-error turns, replayed back on every call so the backend
  /// (stateless across requests) can still resolve "that customer" / a bare
  /// clarifying answer to a question it asked last turn. Captured before the
  /// new user message is appended, so it's prior context only.
  List<Map<String, String>> _recentHistory() {
    final relevant = _messages.where((m) => !m.isError).toList();
    final last = relevant.length > 10 ? relevant.sublist(relevant.length - 10) : relevant;
    return last.map((m) => {'role': m.role == ChatRole.user ? 'user' : 'assistant', 'text': m.text}).toList();
  }

  /// Used by the confirm-input card — submits a specific corrected value as
  /// the next message, same as if the user had typed it themselves.
  Future<void> _submitText(String text) async {
    _inputController.text = text;
    await _send();
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _sending) return;
    final history = _recentHistory();
    _inputController.clear();
    setState(() {
      _messages.add(ChatMessage(role: ChatRole.user, text: text));
      _sending = true;
    });
    _scrollToEnd();

    try {
      final resp = await ref.read(assistantApiProvider).chat(text, history: history);
      setState(() {
        _messages.add(ChatMessage(role: ChatRole.assistant, text: resp.reply, toolCalls: resp.toolCalls));
      });
    } on ApiException catch (e) {
      setState(() {
        _messages.add(ChatMessage(role: ChatRole.assistant, text: e.message, isError: true));
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(role: ChatRole.assistant, text: 'Something went wrong: $e', isError: true));
      });
    } finally {
      setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlassAppBar(title: 'Assistant', subtitle: 'AI-powered workshop helper'),
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= _messages.length) return const _TypingBubble();
                    final message = _messages[i];
                    final ambiguous = (i == _messages.length - 1 && !_sending)
                        ? message.toolCalls.where((t) => t.isAmbiguousInput).firstOrNull
                        : null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MessageBubble(message: message),
                        if (ambiguous != null)
                          _ConfirmInputCard(
                            field: ambiguous.field ?? 'value',
                            rawValue: ambiguous.rawValue ?? '',
                            isUrdu: _isUrdu,
                            onConfirm: _submitText,
                          ),
                      ],
                    );
                  },
                ),
              ),
              if (_speechAvailable)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_listening) ...[
                        Text(_t('Listening…', 'سن رہا ہوں…'), style: const TextStyle(color: AppColors.orange, fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _t('(backspace works if something goes wrong)', '(اگر کچھ غلط ہو تو بیک اسپیس دبائیں)'),
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      for (final entry in _voiceLocales.entries)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ChoiceChip(
                            label: Text(entry.value, style: const TextStyle(fontSize: 11)),
                            selected: _voiceLocale == entry.key,
                            onSelected: (_) => setState(() => _voiceLocale = entry.key),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_speechAvailable)
                      Padding(
                        padding: const EdgeInsets.only(right: 8, bottom: 2),
                        child: GestureDetector(
                          onTap: _toggleListen,
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor: _listening ? AppColors.orange : AppColors.orange.withValues(alpha: 0.15),
                            child: Icon(_listening ? Icons.mic : Icons.mic_none_rounded, color: _listening ? Colors.white : AppColors.orange),
                          ),
                        ),
                      ),
                    Expanded(
                      child: GlassTextField(
                        controller: _inputController,
                        hint: _t('Ask the assistant…', 'اسسٹنٹ سے پوچھیں…'),
                        minLines: 1,
                        maxLines: null,
                        maxLength: 4000,
                        textCapitalization: TextCapitalization.sentences,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.send_rounded, color: AppColors.orange),
                          onPressed: _sending ? null : _send,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when the backend flags a tool argument as garbled/ambiguous (e.g. a
/// voice-to-text phone number with the wrong digit count) instead of
/// silently guessing — a proper labeled input the user can correct, rather
/// than just more free-text chat that risks the same mis-transcription.
class _ConfirmInputCard extends StatefulWidget {
  const _ConfirmInputCard({required this.field, required this.rawValue, required this.isUrdu, required this.onConfirm});
  final String field;
  final String rawValue;
  final bool isUrdu;
  final ValueChanged<String> onConfirm;

  @override
  State<_ConfirmInputCard> createState() => _ConfirmInputCardState();
}

class _ConfirmInputCardState extends State<_ConfirmInputCard> {
  late final _controller = TextEditingController(text: widget.rawValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _t(String en, String ur) => widget.isUrdu ? ur : en;

  String get _label {
    switch (widget.field) {
      case 'phone':
        return _t('Confirm phone number', 'فون نمبر کی تصدیق کریں');
      default:
        return _t('Confirm ${widget.field}', '${widget.field} کی تصدیق کریں');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = widget.field == 'phone';
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        child: GlassCard(
          tint: AppColors.warning,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.edit_note_rounded, size: 16, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Text(_label, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 10),
              GlassTextField(
                controller: _controller,
                hint: widget.rawValue,
                keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.check_circle, color: AppColors.success),
                  onPressed: () {
                    final value = _controller.text.trim();
                    if (value.isNotEmpty) widget.onConfirm(value);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            tint: isUser ? AppColors.orange : (message.isError ? AppColors.danger : null),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                isUser
                    ? Text(message.text, style: const TextStyle(color: AppColors.textPrimary, height: 1.3))
                    : MarkdownBody(
                        data: message.text,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          p: const TextStyle(color: AppColors.textPrimary, height: 1.3, fontSize: 14),
                          strong: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800),
                          em: const TextStyle(color: AppColors.textPrimary, fontStyle: FontStyle.italic),
                          listBullet: const TextStyle(color: AppColors.textPrimary),
                          h1: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 18),
                          h2: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 16),
                          h3: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 15),
                          code: const TextStyle(color: AppColors.orange, backgroundColor: Colors.transparent, fontSize: 13),
                        ),
                      ),
                if (message.toolCalls.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...message.toolCalls.map((t) => Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              t.success ? Icons.check_circle : Icons.error,
                              size: 14,
                              color: t.success ? AppColors.success : AppColors.danger,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                t.describe(),
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: const SizedBox(
            width: 32,
            height: 14,
            child: Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
