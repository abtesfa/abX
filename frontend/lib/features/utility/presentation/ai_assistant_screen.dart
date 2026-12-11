import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../ai/data/ai_chat_local_data_source.dart';
import '../../../core/config/app_config.dart';
import '../../profile/data/profile_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({
    super.key,
    this.initialMode = 'conversation',
  });

  final String initialMode;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _dataSource = AiChatLocalDataSource.instance;

  final List<_ChatMessage> _messages = [];
  List<Map<String, dynamic>> _conversations = [];

  String? _conversationId;
  late String _mode;

  bool _sending = false;
  bool _loadingHistory = false;

  static const _modes = {
    'conversation': 'Conversations',
    'study_help': 'Study Help',
    'project_ideas': 'Project Ideas',
  };

  @override
  void initState() {
    super.initState();
    _mode = _modes.containsKey(widget.initialMode)
        ? widget.initialMode
        : 'conversation';
    _initialize();
  }

  Future<void> _initialize() async {
    await _refreshConversations();

    if (!mounted) return;

    if (_conversations.isNotEmpty && _mode == 'conversation') {
      await _loadConversation(
        _conversations.first['id'].toString(),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshConversations() async {
    final conversations = await _dataSource.getConversations();

    if (!mounted) return;

    setState(() {
      _conversations = conversations;
    });
  }

  Future<void> _newConversation({String? mode}) async {
    if (_sending) return;

    setState(() {
      _conversationId = null;
      _messages.clear();
      if (mode != null) _mode = mode;
    });

    _controller.clear();
  }

  Future<void> _changeMode(String mode) async {
    if (_mode == mode || _sending) return;

    await _newConversation(mode: mode);
  }

  Future<void> _loadConversation(String id) async {
    if (_sending) return;

    setState(() {
      _loadingHistory = true;
      _conversationId = id;
    });

    try {
      final conversation = await _dataSource.getConversation(id);
      final messages = await _dataSource.getMessages(id);

      if (!mounted) return;

      setState(() {
        _mode = conversation?['mode']?.toString() ?? 'conversation';
        _messages
          ..clear()
          ..addAll(
            messages.map(
              (message) => _ChatMessage(
                text: message['content'].toString(),
                isUser: message['role'] == 'user',
              ),
            ),
          );
      });

      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() => _loadingHistory = false);
      }
    }
  }

  Future<void> _deleteConversation(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete conversation?'),
        content: const Text(
          'This will permanently delete this conversation and its messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _dataSource.deleteConversation(id);
    if (_conversationId == id) {
      await _newConversation();
    }
    await _refreshConversations();
  }

 
Future<void> _send() async {
  final message = _controller.text.trim();

  if (message.isEmpty || _sending) return;

  final selectedMode = _mode;

  setState(() {
    _messages.add(_ChatMessage(text: message, isUser: true));
    _controller.clear();
    _sending = true;
  });

  _scrollToBottom();

  String? conversationId;

  try {
    _conversationId ??= await _dataSource.createConversation(
      mode: selectedMode,
      title: message.length > 45
          ? '${message.substring(0, 45)}...'
          : message,
    );

    conversationId = _conversationId!;

    await _dataSource.addMessage(
      conversationId: conversationId,
      role: 'user',
      content: message,
    );

    // Exclude the latest message because the backend adds it separately.
    final previousMessages = _messages
        .take(_messages.length - 1)
        .where((item) => item.text.trim().isNotEmpty)
        .toList();

    // Send only the most recent 40 previous messages.
    final history = previousMessages
        .reversed
        .take(40)
        .toList()
        .reversed
        .map((item) => {
              'role': item.isUser ? 'user' : 'assistant',
              'content': item.text,
            })
        .toList();

    final accessToken = await ProfileService.token();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Sign in before using the AI assistant.');
    }

    final apiUrl = '${AppConfig.apiBaseUrl}/ai/chat';

    final response = await http
        .post(
          Uri.parse(apiUrl),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $accessToken',
          },
          body: jsonEncode({
            'message': message,
            'mode': selectedMode,
            'history': history,
          }),
        )
        .timeout(const Duration(seconds: 75));

    Map<String, dynamic> body = {};

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } on FormatException {
      throw Exception(
        'The backend returned an invalid response. '
        'Check the backend logs.',
      );
    }

    if (response.statusCode != 200 || body['success'] != true) {
      final serverMessage = body['message']?.toString();

      throw Exception(
        serverMessage ??
            'AI request failed with HTTP ${response.statusCode}.',
      );
    }

    final answer = body['answer']?.toString().trim();

    if (answer == null || answer.isEmpty) {
      throw Exception('The AI service returned an empty answer.');
    }

    await _dataSource.addMessage(
      conversationId: conversationId,
      role: 'assistant',
      content: answer,
    );

    if (!mounted) return;

    setState(() {
      _messages.add(
        _ChatMessage(text: answer, isUser: false),
      );
    });

    await _refreshConversations();

  } catch (error, stackTrace) {
    debugPrint('AI Assistant request failed: $error');
    debugPrintStack(stackTrace: stackTrace);

    final errorMessage = error.toString().startsWith('Exception: ')
        ? error.toString().substring('Exception: '.length)
        : error.toString();

    // Save the error locally, but do not let a database failure
    // hide the original network/API error.
    if (conversationId != null) {
      try {
        await _dataSource.addMessage(
          conversationId: conversationId,
          role: 'assistant',
          content: 'Request failed: $errorMessage',
        );
      } catch (databaseError) {
        debugPrint('Could not save AI error message: $databaseError');
      }
    }

    if (!mounted) return;

    setState(() {
      _messages.add(
        _ChatMessage(
          text: 'Unable to get an AI response.\n$errorMessage',
          isUser: false,
        ),
      );
    });

  } finally {
    if (mounted) {
      setState(() => _sending = false);
      _scrollToBottom();
    }
  }
}


  void _usePrompt(String prompt) {
    _controller.text = prompt;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  String get _modeTitle => _modes[_mode] ?? 'Conversations';

  String get _modeSubtitle {
    switch (_mode) {
      case 'study_help':
        return 'Your personal learning companion';
      case 'project_ideas':
        return 'Turn your ideas into projects';
      default:
        return 'Your intelligent workspace';
    }
  }

  List<String> get _suggestions {
    switch (_mode) {
      case 'study_help':
        return [
          'Explain a difficult topic simply',
          'Create a study plan for this week',
          'Quiz me on a subject',
        ];
      case 'project_ideas':
        return [
          'Suggest useful Flutter project ideas',
          'Help me plan a software project',
          'Suggest features for my application',
        ];
      default:
        return [
          'Explain clean architecture simply',
          'Help me organize my work',
          'Give me ideas for improving productivity',
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AbxAppBar(
        title: 'AI Assistant',
        subtitle: _modeSubtitle,
        action: IconButton(
          tooltip: 'New conversation',
          onPressed: _sending ? null : () => _newConversation(),
          icon: const Icon(Icons.add_comment_outlined),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850;

          return Row(
            children: [
              if (wide) _buildSidebar(),
              Expanded(
                child: _buildChatArea(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 255,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _sending ? null : () => _newConversation(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New conversation'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: _modes.entries.map((entry) {
                final selected = _mode == entry.key;

                final icon = switch (entry.key) {
                  'study_help' => Icons.school_outlined,
                  'project_ideas' => Icons.lightbulb_outline,
                  _ => Icons.chat_bubble_outline,
                };

                return Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: ListTile(
                    dense: true,
                    selected: selected,
                    selectedTileColor:
                        AppColors.paleCoral.withValues(alpha: 0.55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                    leading: Icon(
                      icon,
                      size: 19,
                      color: selected ? AppColors.coral : AppColors.secondary,
                    ),
                    title: Text(
                      entry.value,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    onTap: () => _changeMode(entry.key),
                  ),
                );
              }).toList(),
            ),
          ),
          Divider(color: AppColors.border, height: 25),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'RECENT CHATS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.secondary,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                Text(
                  '${_conversations.length}',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _conversations.isEmpty
                ? Center(
                    child: Text(
                      'No conversations yet',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.secondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final item = _conversations[index];
                      final id = item['id'].toString();
                      final selected = id == _conversationId;

                      return ListTile(
                        dense: true,
                        selected: selected,
                        selectedTileColor:
                            AppColors.paleCoral.withValues(alpha: 0.45),
                        title: Text(
                          item['title']?.toString() ?? 'New conversation',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        leading: const Icon(
                          Icons.chat_outlined,
                          size: 16,
                        ),
                        trailing: IconButton(
                          tooltip: 'Delete',
                          visualDensity: VisualDensity.compact,
                          onPressed:
                              _sending ? null : () => _deleteConversation(id),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 16,
                          ),
                        ),
                        onTap: () => _loadConversation(id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatArea() {
    return Column(
      children: [
        _buildModeSelector(),
        Expanded(
          child: _loadingHistory
              ? const Center(child: CircularProgressIndicator())
              : _messages.isEmpty
                  ? _buildWelcome()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _messages.length) {
                          return const _TypingIndicator();
                        }

                        return _MessageBubble(
                          message: _messages[index],
                        );
                      },
                    ),
        ),
        _buildComposer(),
      ],
    );
  }

  Widget _buildModeSelector() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: _modes.entries.map((entry) {
          final selected = _mode == entry.key;

          return ChoiceChip(
            label: Text(
              entry.value,
              style: const TextStyle(fontSize: 11),
            ),
            selected: selected,
            onSelected: _sending ? null : (_) => _changeMode(entry.key),
            selectedColor: AppColors.paleCoral,
            side: BorderSide(
              color: selected ? AppColors.coral : AppColors.border,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWelcome() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: AppColors.paleCoral,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.auto_awesome,
                  color: AppColors.coral,
                  size: 32,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'How can I help you?',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'You are using $_modeTitle. Start a conversation below.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 25),
              ..._suggestions.map(
                (suggestion) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: InkWell(
                    onTap: () => _usePrompt(suggestion),
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: AppColors.coral,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              suggestion,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 12,
                            color: AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border(
            top: BorderSide(color: AppColors.border),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: !_sending,
                minLines: 1,
                maxLines: 5,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Message your AI assistant...',
                  hintStyle: const TextStyle(fontSize: 12),
                  filled: true,
                  fillColor: AppColors.cream,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            IconButton.filled(
              onPressed: _sending ? null : _send,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.coral,
                foregroundColor: AppColors.white,
                fixedSize: const Size(47, 47),
              ),
              icon: const Icon(Icons.send_rounded, size: 19),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isUser,
  });

  final String text;
  final bool isUser;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 650),
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: message.isUser ? AppColors.paleCoral : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: SelectableText(
          message.text,
          style: TextStyle(
            fontSize: 13,
            height: 1.55,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(
              'AI is thinking...',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
