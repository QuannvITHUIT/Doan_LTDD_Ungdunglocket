import 'package:flutter/material.dart';

import 'api_service.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Map<String, dynamic>> chats = [];
  Map<String, dynamic>? user;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    try {
      final results = await Future.wait([
        ApiService.me(),
        ApiService.messages(),
      ]);

      if (!mounted) return;
      setState(() {
        user = results[0] as Map<String, dynamic>;
        chats = results[1] as List<Map<String, dynamic>>;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể tải tin nhắn')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar =
        user?['avatar']?.toString() ?? 'https://i.pravatar.cc/150?img=12';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Tin nhắn',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey,
                        backgroundImage: NetworkImage(avatar),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(child: _buildMessageList()),
              ],
            ),
          ),
          Positioned(
            bottom: 22,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 190,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF111111).withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildBottomIcon(
                      icon: Icons.grid_view_rounded,
                      isActive: false,
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),
                    _buildBottomIcon(
                      icon: Icons.home_filled,
                      isActive: false,
                      onTap: () {
                        Navigator.pop(context);
                      },
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: _buildBottomIcon(
                            icon: Icons.chat_bubble,
                            isActive: true,
                            onTap: () {},
                          ),
                        ),
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.yellow,
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              '1',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.yellow),
      );
    }

    if (chats.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có tin nhắn',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      itemCount: chats.length,
      separatorBuilder: (_, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final chat = chats[index];
        return _MessageTile(
          id: chat['id'] as int,
          name: chat['name'].toString(),
          time: _formatMessageTime(chat['time']?.toString()),
          message: chat['message'].toString(),
          avatar: chat['avatar'].toString(),
          hasStory: chat['hasStory'] == true,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  friendId: chat['id'] as int,
                  friendName: chat['name'].toString(),
                  friendAvatar: chat['avatar'].toString(),
                ),
              ),
            ).then((_) => _loadMessages());
          },
        );
      },
    );
  }

  String _formatMessageTime(String? value) {
    if (value == null || value.isEmpty) return '';
    final date = DateTime.tryParse(value);
    if (date == null) return value;

    final diff = DateTime.now().difference(date.toLocal());
    if (diff.inMinutes < 1) return 'vừa xong';
    if (diff.inHours < 1) return '${diff.inMinutes}p';
    if (diff.inDays < 1) return '${diff.inHours}g';
    return '${diff.inDays}ng';
  }

  Widget _buildBottomIcon({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(
        icon,
        color: isActive ? Colors.white : Colors.white70,
        size: 24,
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  final int id;
  final String name;
  final String time;
  final String message;
  final String avatar;
  final bool hasStory;
  final VoidCallback onTap;

  const _MessageTile({
    required this.id,
    required this.name,
    required this.time,
    required this.message,
    required this.avatar,
    required this.hasStory,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: hasStory ? Colors.yellow : Colors.grey.shade700,
                width: 3,
              ),
            ),
            child: CircleAvatar(
              radius: 31,
              backgroundColor: Colors.grey.shade800,
              backgroundImage: NetworkImage(avatar),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        time,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right,
            color: Colors.white.withValues(alpha: 0.55),
            size: 30,
          ),
        ],
      ),
    );
  }
}
