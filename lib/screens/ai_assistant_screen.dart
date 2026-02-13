import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:period_tracking/view_models/ai_assistant_view_model.dart';

class AiAssistantScreen extends StatefulWidget {
  final bool isPartnerMode;
  final String? memberIdForContext;

  const AiAssistantScreen({super.key, this.isPartnerMode = false, this.memberIdForContext});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final AiAssistantViewModel _viewModel;
  List<Map<String, String>> _messages = [];
  bool _isLoading = true;

  final _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 0,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  @override
  void initState() {
    super.initState();
    _viewModel = AiAssistantViewModel(
      isPartnerMode: widget.isPartnerMode,
      memberIdForContext: widget.memberIdForContext,
    );
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    try {
      final messages = await _viewModel.init();
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      _logger.e('Failed to load AI messages: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    if (_controller.text.isEmpty || _isLoading) return;

    final text = _controller.text;
    _controller.clear();

    setState(() {
      _messages.add({'sender': 'You', 'text': text});
      _isLoading = true;
    });

    _scrollToBottom();

    final response = await _viewModel.sendMessage(text);

    _logger.d('AI response: $response');

    if (!mounted) return;
    setState(() {
      _messages.add({'sender': 'Assistant', 'text': response});
      _isLoading = false;
    });

    _scrollToBottom();
    if (!widget.isPartnerMode) _viewModel.saveMessages(_messages);
  }

  void _onExampleQuestion(String question) {
    _controller.text = question;
    _sendMessage();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
    final showExampleChips = widget.isPartnerMode && _messages.length <= 1 && !_isLoading;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isPartnerMode ? 'Support your partner' : 'Health Companion'),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty && _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      ...List.generate(_messages.length, (index) {
                        final message = _messages[index];
                        final isUser = message['sender'] == 'You';
                        return _buildMessage(isUser, message['text'] ?? '');
                      }),
                      if (showExampleChips) _buildExampleQuestions(),
                    ],
                  ),
          ),
          if (_isLoading && _messages.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            ),
          _buildChatInput(),
        ],
      ),
    );
  }

  Widget _buildExampleQuestions() {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: AiAssistantViewModel.partnerExampleQuestions
            .map((q) => ActionChip(
                  label: Text(q, style: const TextStyle(fontSize: 13)),
                  onPressed: () => _onExampleQuestion(q),
                  backgroundColor: Colors.pink.shade50,
                ))
            .toList(),
      ),
    );
  }

  static String _stripMarkdownStars(String text) {
    return text
        .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'__(.+?)__'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'_(.+?)_'), (m) => m.group(1)!)
        .replaceAll('*', '')
        .trim();
  }

  Widget _buildMessage(bool isUser, String text) {
    final displayText = isUser ? text : _stripMarkdownStars(text);
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isUser ? Colors.pink.shade300 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          displayText,
          style: TextStyle(color: isUser ? Colors.white : Colors.black87),
        ),
      ),
    );
  }

  Widget _buildChatInput() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: widget.isPartnerMode ? 'Ask how to support your partner...' : 'Ask anything about your health...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}
