import 'package:flutter/material.dart';

import 'api_service.dart';
import 'browser_camera_capture.dart';
import 'history_grid_screen.dart';
import 'memories_screen.dart';
import 'messages_screen.dart';
import 'post_media.dart';
import 'profile_screen.dart';
import 'view_post_screen.dart';

class HistoryScreen extends StatefulWidget {
  final int? initialPostId;

  const HistoryScreen({
    super.key,
    this.initialPostId,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final PageController pageController = PageController();
  List<Map<String, dynamic>> posts = [];
  Map<String, dynamic>? user;
  int currentIndex = 0;
  bool isLoading = true;

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    try {
      final results = await Future.wait([
        ApiService.me(),
        ApiService.posts(),
      ]);
      if (!mounted) return;
      setState(() {
        user = results[0] as Map<String, dynamic>;
        posts = results[1] as List<Map<String, dynamic>>;
        isLoading = false;
      });
      _jumpToInitialPost();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể tải lịch sử ảnh')),
      );
    }
  }

  void _jumpToInitialPost() {
    final initialPostId = widget.initialPostId;
    if (initialPostId == null) return;

    final index = posts.indexWhere((post) => post['id'] == initialPostId);
    if (index < 0) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !pageController.hasClients) return;
      pageController.jumpToPage(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final avatar =
        user?['avatar']?.toString() ?? 'https://i.pravatar.cc/200?img=12';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _buildContent()),
            Positioned(
              top: 12,
              left: 22,
              right: 22,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _RoundIconButton(
                    icon: Icons.home_filled,
                    onTap: () => Navigator.popUntil(
                      context,
                      (route) => route.isFirst,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Mọi người',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.white70,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white12,
                      backgroundImage: NetworkImage(avatar),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 20,
              left: 28,
              right: 28,
              child: _BottomHistoryBar(
                image: posts.isEmpty
                    ? null
                    : posts[currentIndex.clamp(0, posts.length - 1)]
                        ['image']
                        ?.toString(),
                mediaType: posts.isEmpty
                    ? 'image'
                    : posts[currentIndex.clamp(0, posts.length - 1)]
                            ['mediaType']
                            ?.toString() ??
                        'image',
                onHomeTap: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.yellow),
      );
    }

    if (posts.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có ảnh nào',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return PageView.builder(
      controller: pageController,
      scrollDirection: Axis.vertical,
      pageSnapping: true,
      physics: const PageScrollPhysics(),
      itemCount: posts.length,
      onPageChanged: (index) {
        setState(() {
          currentIndex = index;
        });
      },
      itemBuilder: (context, index) {
        return _HistoryPostPage(post: posts[index]);
      },
    );
  }
}

class _HistoryPostPage extends StatelessWidget {
  final Map<String, dynamic> post;

  const _HistoryPostPage({required this.post});

  @override
  Widget build(BuildContext context) {
    final image = post['image']?.toString() ?? '';
    final mediaType = post['mediaType']?.toString() ?? 'image';
    final author = post['name']?.toString() ?? 'Bạn bè';
    final avatar = post['avatar']?.toString() ?? '';
    final caption = post['caption']?.toString() ?? '';
    final time = _formatPostTime(post['createdAt']?.toString());
    final canDelete = post['canDelete'] == 1 || post['canDelete'] == true;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF2A2418),
            Colors.black,
            Color(0xFF141008),
          ],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 92),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 112),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ViewPostScreen(post: post),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.symmetric(horizontal: 22),
                          constraints: const BoxConstraints(
                            maxWidth: 560,
                            maxHeight: 680,
                          ),
                          child: AspectRatio(
                            aspectRatio: 0.76,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(34),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  PostMedia(
                                    media: image,
                                    mediaType: mediaType,
                                  ),
                                  if (canDelete)
                                    Positioned(
                                      top: 14,
                                      right: 14,
                                      child: _DeletePostButton(
                                        postId: post['id'] as int,
                                      ),
                                    ),
                                  if (caption.isNotEmpty)
                                    Positioned(
                                      left: 18,
                                      right: 18,
                                      bottom: 18,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.68),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: Text(
                                            caption,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 56),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.white12,
                          backgroundImage:
                              avatar.isEmpty ? null : NetworkImage(avatar),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          author,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          time,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (!canDelete) ...[
                      const SizedBox(height: 22),
                      _MessageComposer(post: post),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatPostTime(String? value) {
    if (value == null || value.isEmpty) return '';

    final date = DateTime.tryParse(value);
    if (date == null) return '';

    final difference = DateTime.now().difference(date.toLocal());
    if (difference.inMinutes < 1) return 'vừa xong';
    if (difference.inHours < 1) return '${difference.inMinutes}p';
    if (difference.inDays < 1) return '${difference.inHours}g';
    return '${difference.inDays}ng';
  }
}

class _DeletePostButton extends StatelessWidget {
  final int postId;

  const _DeletePostButton({required this.postId});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.58),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: 'Xoá ảnh',
        onPressed: () async {
          final shouldDelete = await showDialog<bool>(
            context: context,
            builder: (context) {
              return AlertDialog(
                backgroundColor: const Color(0xFF1E1E1E),
                title: const Text(
                  'Xoá ảnh?',
                  style: TextStyle(color: Colors.white),
                ),
                content: const Text(
                  'Ảnh này sẽ bị xoá khỏi lịch sử của bạn.',
                  style: TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Huỷ'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Xoá'),
                  ),
                ],
              );
            },
          );

          if (shouldDelete != true) return;

          try {
            await ApiService.deletePost(postId);
            if (!context.mounted) return;
            final state =
                context.findAncestorStateOfType<_HistoryScreenState>();
            state?._loadPosts();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã xoá ảnh')),
            );
          } catch (_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Không thể xoá ảnh')),
            );
          }
        },
        icon: const Icon(
          Icons.delete_outline,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _MessageComposer extends StatefulWidget {
  final Map<String, dynamic> post;

  const _MessageComposer({required this.post});

  @override
  State<_MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<_MessageComposer> {
  final TextEditingController controller = TextEditingController();
  bool isSending = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = controller.text.trim();
    if (body.isEmpty || isSending) return;

    final receiverId = widget.post['userId'] as int?;
    final postId = widget.post['id'] as int?;
    if (receiverId == null || postId == null) return;

    setState(() {
      isSending = true;
    });

    try {
      await ApiService.sendMessage(
        receiverId: receiverId,
        body: body,
        postId: postId,
      );
      if (!mounted) return;
      controller.clear();
      setState(() {
        isSending = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Đã gửi tin nhắn')),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isSending = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Không thể gửi tin nhắn')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 36),
      padding: const EdgeInsets.fromLTRB(18, 6, 12, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Gửi tin nhắn...',
                hintStyle: TextStyle(
                  color: Colors.white70,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: isSending ? null : _send,
            icon: const Icon(
              Icons.send_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomHistoryBar extends StatelessWidget {
  final String? image;
  final String mediaType;
  final VoidCallback onHomeTap;

  const _BottomHistoryBar({
    required this.image,
    required this.mediaType,
    required this.onHomeTap,
  });

  Future<void> _downloadMedia(BuildContext context) async {
    final currentMedia = image;
    if (currentMedia == null || currentMedia.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mediaType == 'video'
                ? 'Không có video để tải'
                : 'Không có ảnh để tải',
          ),
        ),
      );
      return;
    }

    final saved = await saveCapturedImageToFile(currentMedia);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? (mediaType == 'video'
                    ? 'Đã tải video về máy'
                    : 'Đã tải ảnh về máy')
                : (mediaType == 'video'
                    ? 'Không thể tải video'
                    : 'Không thể tải ảnh'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _RoundIconButton(
          icon: Icons.grid_view_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryGridScreen()),
            );
          },
        ),
        const Spacer(),
        Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(34),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MemoriesScreen()),
                  );
                },
                icon: const Icon(
                  Icons.calendar_month_rounded,
                  color: Colors.white70,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.yellow, width: 5),
                  color: Colors.white,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onHomeTap,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MessagesScreen(),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white70,
                      size: 28,
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Colors.yellow,
                        shape: BoxShape.circle,
                      ),
                      child: const Text(
                        '2',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        _RoundIconButton(
          icon: Icons.ios_share_rounded,
          onTap: () => _downloadMedia(context),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white10),
        ),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}
