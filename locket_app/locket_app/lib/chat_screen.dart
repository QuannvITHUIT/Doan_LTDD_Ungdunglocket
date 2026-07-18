import 'package:flutter/material.dart';

import 'api_service.dart';
import 'post_media.dart';

class ChatScreen extends StatefulWidget {
  final int friendId;
  final String friendName;
  final String friendAvatar;

  const ChatScreen({
    super.key,
    required this.friendId,
    required this.friendName,
    required this.friendAvatar,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  List<Map<String, dynamic>> messages = [];
  bool isLoading = true;
  bool isSending = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final loaded = await ApiService.conversationMessages(widget.friendId);
      if (!mounted) return;
      setState(() {
        messages = loaded;
        isLoading = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể tải cuộc trò chuyện')),
      );
    }
  }

  Future<void> _sendMessage() async {
    final body = messageController.text.trim();
    if (body.isEmpty || isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      final message = await ApiService.sendMessage(
        receiverId: widget.friendId,
        body: body,
      );
      if (!mounted) return;
      messageController.clear();
      setState(() {
        messages.add(message);
        isSending = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isSending = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể gửi tin nhắn')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 16, 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.white12,
                    backgroundImage: NetworkImage(widget.friendAvatar),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.friendName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildMessages()),
            _ChatInput(
              controller: messageController,
              isSending: isSending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.yellow),
      );
    }

    if (messages.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có tin nhắn',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        return _MessageBubble(
          message: messages[index],
          onDelete: () => _deleteMessage(messages[index]),
        );
      },
    );
  }

  Future<void> _deleteMessage(Map<String, dynamic> message) async {
    if (message['isMine'] != true) return;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text(
            'Xóa tin nhắn?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Tin nhắn này sẽ bị xóa khỏi cuộc trò chuyện.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
    if (shouldDelete != true) return;

    try {
      await ApiService.deleteMessage(message['id'] as int);
      if (!mounted) return;
      setState(() {
        messages.removeWhere((item) => item['id'] == message['id']);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xóa tin nhắn')),
      );
    }
  }
}

class _MessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;
  final VoidCallback onDelete;

  const _MessageBubble({
    required this.message,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isMine = message['isMine'] == true;
    final postImage = message['postImage']?.toString() ?? '';
    final postMediaType = message['postMediaType']?.toString() ?? 'image';
    final postCaption = message['postCaption']?.toString() ?? '';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: isMine ? onDelete : null,
        child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFFE8B63E) : const Color(0xFF242426),
          borderRadius: BorderRadius.circular(20),
        ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (postImage.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 180,
                  height: 220,
                  child: PostMedia(
                    media: postImage,
                    mediaType: postMediaType,
                  ),
                ),
              ),
              if (postCaption.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  postCaption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isMine ? Colors.black87 : Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 8),
            ],
            Text(
              message['body']?.toString() ?? '',
              style: TextStyle(
                color: isMine ? Colors.black : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  const _ChatInput({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 4, 8, 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B1D),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Nhắn tin...',
                  hintStyle: TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
            IconButton(
              onPressed: isSending ? null : onSend,
              icon: const Icon(Icons.send_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
