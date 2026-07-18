import 'dart:ui';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'history_screen.dart';
import 'post_media.dart';
import 'profile_screen.dart';

class MemoriesScreen extends StatefulWidget {
  const MemoriesScreen({super.key});

  @override
  State<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends State<MemoriesScreen> {
  List<Map<String, dynamic>> posts = [];
  Map<String, dynamic>? user;
  bool isLoading = true;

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
      final profile = results[0] as Map<String, dynamic>;
      final allPosts = results[1] as List<Map<String, dynamic>>;
      final userId = profile['id']?.toString();
      setState(() {
        user = profile;
        posts = allPosts
            .where((post) => post['userId']?.toString() == userId)
            .toList();
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể tải kỷ niệm')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar =
        user?['avatar']?.toString() ?? 'https://i.pravatar.cc/200?img=12';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: _Background(posts: posts)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
                  child: Row(
                    children: [
                      _RoundIconButton(
                        icon: Icons.home_filled,
                        onTap: () => Navigator.popUntil(
                          context,
                          (route) => route.isFirst,
                        ),
                      ),
                      const Expanded(
                        child: Text(
                          'Kỷ niệm',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                          ),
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
                          radius: 32,
                          backgroundColor: Colors.white12,
                          backgroundImage: NetworkImage(avatar),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _buildContent()),
              ],
            ),
          ),
        ],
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
          'Chưa có kỷ niệm nào',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final groups = _groupPostsByMonth(posts);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 120),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: 28),
      itemBuilder: (context, index) {
        final group = groups[index];
        return _MonthMemoryCard(
          month: group.month,
          posts: group.posts,
          onPostTap: (post) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => HistoryScreen(initialPostId: post['id'] as int),
              ),
            ).then((_) => _loadPosts());
          },
        );
      },
    );
  }

  List<_MonthPostGroup> _groupPostsByMonth(List<Map<String, dynamic>> source) {
    final grouped = <String, _MonthPostGroup>{};

    for (final post in source) {
      final date = DateTime.tryParse(post['createdAt']?.toString() ?? '');
      if (date == null) continue;

      final localDate = date.toLocal();
      final key = '${localDate.year}-${localDate.month}';
      grouped.putIfAbsent(
        key,
        () => _MonthPostGroup(
          month: DateTime(localDate.year, localDate.month),
          posts: [],
        ),
      );
      grouped[key]!.posts.add(post);
    }

    final groups = grouped.values.toList()
      ..sort((a, b) => b.month.compareTo(a.month));
    return groups;
  }
}

class _MonthMemoryCard extends StatelessWidget {
  final DateTime month;
  final List<Map<String, dynamic>> posts;
  final ValueChanged<Map<String, dynamic>> onPostTap;

  const _MonthMemoryCard({
    required this.month,
    required this.posts,
    required this.onPostTap,
  });

  @override
  Widget build(BuildContext context) {
    final monthPostsByDay = <int, Map<String, dynamic>>{};
    for (final post in posts) {
      final date = DateTime.tryParse(post['createdAt']?.toString() ?? '');
      if (date == null) continue;
      monthPostsByDay.putIfAbsent(date.toLocal().day, () => post);
    }

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final tiles = List<int>.generate(daysInMonth, (index) => index + 1);

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF302A1D).withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                color: Colors.white.withValues(alpha: 0.10),
                child: Text(
                  _formatMonth(month),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1,
                  ),
                  itemCount: tiles.length,
                  itemBuilder: (context, index) {
                    final day = tiles[index];
                    final post = monthPostsByDay[day];

                    if (post == null) {
                      return Center(
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    }

                    return GestureDetector(
                      onTap: () => onPostTap(post),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: PostMedia(
                          media: post['image'].toString(),
                          mediaType: post['mediaType']?.toString() ?? 'image',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatMonth(DateTime date) {
    return 'tháng ${date.month} ${date.year}';
  }
}

class _Background extends StatelessWidget {
  final List<Map<String, dynamic>> posts;

  const _Background({required this.posts});

  @override
  Widget build(BuildContext context) {
    final image = posts.isEmpty ? '' : posts.first['image']?.toString() ?? '';

    return Stack(
      fit: StackFit.expand,
      children: [
        if (image.isNotEmpty)
          PostMedia(
            media: image,
            mediaType: posts.first['mediaType']?.toString() ?? 'image',
          )
        else
          const SizedBox(),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(color: Colors.black.withValues(alpha: 0.58)),
        ),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x66120F0A),
                Color(0xAA211A0D),
                Colors.black,
              ],
            ),
          ),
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
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white10),
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}

class _MonthPostGroup {
  final DateTime month;
  final List<Map<String, dynamic>> posts;

  _MonthPostGroup({
    required this.month,
    required this.posts,
  });
}
