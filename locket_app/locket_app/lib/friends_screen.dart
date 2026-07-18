import 'package:flutter/material.dart';

import 'api_service.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController friendEmailController = TextEditingController();
  List<Map<String, dynamic>> friends = [];
  List<Map<String, dynamic>> incomingRequests = [];
  List<Map<String, dynamic>> outgoingRequests = [];
  Map<String, dynamic>? user;
  double _dragDownDistance = 0;
  bool _isPopping = false;
  bool isLoading = true;
  bool isAddingFriend = false;
  bool showAllFriends = false;

  @override
  void dispose() {
    friendEmailController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    try {
      final results = await Future.wait([
        ApiService.me(),
        ApiService.friends(),
        ApiService.friendRequests(),
      ]);

      if (!mounted) return;
      final requests = results[2] as Map<String, dynamic>;
      setState(() {
        user = results[0] as Map<String, dynamic>;
        friends = results[1] as List<Map<String, dynamic>>;
        incomingRequests = _asList(requests['incoming']);
        outgoingRequests = _asList(requests['outgoing']);
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể tải danh sách bạn bè')),
      );
    }
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    return (value as List? ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> _addFriendByEmail() async {
    final email = friendEmailController.text.trim();
    if (email.isEmpty) {
      _showMessage('Vui lòng nhập email bạn bè');
      return;
    }

    setState(() {
      isAddingFriend = true;
    });

    try {
      await ApiService.addFriendByEmail(email);
      friendEmailController.clear();
      showAllFriends = true;
      await _loadFriends();
      _showMessage('Đã gửi lời mời kết bạn');
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Không thể thêm bạn bè');
    } finally {
      if (mounted) {
        setState(() {
          isAddingFriend = false;
        });
      }
    }
  }

  Future<void> _acceptRequest(int id) async {
    try {
      await ApiService.acceptFriendRequest(id);
      await _loadFriends();
      _showMessage('Đã đồng ý lời mời');
    } catch (_) {
      _showMessage('Không thể đồng ý lời mời');
    }
  }

  Future<void> _deleteRequest(int id, String message) async {
    try {
      await ApiService.deleteFriendRequest(id);
      await _loadFriends();
      _showMessage(message);
    } catch (_) {
      _showMessage('Không thể cập nhật lời mời');
    }
  }

  Future<void> _deleteFriend(Map<String, dynamic> friend) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text('Xóa bạn?', style: TextStyle(color: Colors.white)),
          content: Text(
            'Bạn muốn xóa ${friend['name']} khỏi danh sách bạn bè?',
            style: const TextStyle(color: Colors.white70),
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
      await ApiService.deleteFriend(friend['id'] as int);
      await _loadFriends();
      _showMessage('Đã xóa bạn');
    } catch (_) {
      _showMessage('Không thể xóa bạn');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_isPopping) return;

    final delta = details.delta.dy;

    if (delta > 0) {
      _dragDownDistance += delta;
    } else {
      _dragDownDistance = 0;
    }

    if (_dragDownDistance > 90) {
      _isPopping = true;
      Navigator.pop(context);
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    _dragDownDistance = 0;
  }

  @override
  Widget build(BuildContext context) {
    final friendLimit = user?['friendLimit'] as int? ?? 20;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: _handleDragUpdate,
        onVerticalDragEnd: _handleDragEnd,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF151515),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${friends.length} / $friendLimit người bạn',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mời một người bạn để tiếp tục',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 50,
                      padding: const EdgeInsets.only(left: 14, right: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF242424),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search,
                              color: Colors.white70, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: friendEmailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Nhập email để thêm bạn',
                                hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                              ),
                              onSubmitted: (_) => _addFriendByEmail(),
                            ),
                          ),
                          IconButton(
                            onPressed:
                                isAddingFriend ? null : _addFriendByEmail,
                            icon: isAddingFriend
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.yellow,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_add_alt_1,
                                    color: Colors.yellow,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: const [
                        _FriendAppIcon(
                          icon: Icons.message,
                          label: 'Messenger',
                          bgColor: Color(0xFF1877F2),
                        ),
                        _FriendAppIcon(
                          icon: Icons.camera_alt,
                          label: 'Insta',
                          bgColor: Color(0xFFE1306C),
                        ),
                        _FriendAppIcon(
                          icon: Icons.sms,
                          label: 'Tin nhắn',
                          bgColor: Color(0xFF34C759),
                        ),
                        _FriendAppIcon(
                          icon: Icons.link,
                          label: 'Khác',
                          bgColor: Color(0xFF3A3A3A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Icon(Icons.people_alt_outlined,
                                color: Colors.white70, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Bạn bè của bạn',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildRequestsSection(),
                      if (incomingRequests.isNotEmpty ||
                          outgoingRequests.isNotEmpty)
                        const SizedBox(height: 10),
                      Expanded(child: _buildFriendList()),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: friends.length <= 3
                            ? null
                            : () {
                                setState(() {
                                  showAllFriends = true;
                                });
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF242424),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            showAllFriends || friends.length <= 3
                                ? 'Đã hiển thị tất cả'
                                : 'Xem thêm',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Icon(Icons.ios_share_outlined,
                                color: Colors.white70, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Chia sẻ liên kết Locket của bạn',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildShareTile(
                        icon: Icons.message,
                        title: 'Messenger',
                        color: const Color(0xFF1877F2),
                      ),
                      _buildShareTile(
                        icon: Icons.camera_alt,
                        title: 'Tin nhắn Instagram',
                        color: const Color(0xFFE1306C),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFriendList() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.yellow),
      );
    }

    if (friends.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có bạn bè',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    final visibleFriends =
        showAllFriends ? friends : friends.take(3).toList(growable: false);

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: visibleFriends.length,
      separatorBuilder: (_, index) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final friend = visibleFriends[index];

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 2,
          ),
          leading: CircleAvatar(
            radius: 24,
            backgroundColor: Colors.yellow,
            child: CircleAvatar(
              radius: 21,
              backgroundImage: NetworkImage(friend['avatar'].toString()),
            ),
          ),
          title: Text(
            friend['name'].toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: friend['email'] == null
              ? null
              : Text(
                  friend['email'].toString(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 13,
                  ),
                ),
          trailing: const Icon(
            Icons.more_horiz,
            color: Colors.white70,
          ),
          onTap: () => _deleteFriend(friend),
          onLongPress: () => _deleteFriend(friend),
        );
      },
    );
  }

  Widget _buildRequestsSection() {
    if (incomingRequests.isEmpty && outgoingRequests.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        for (final request in incomingRequests)
          _RequestTile(
            request: request,
            label: 'Muốn kết bạn với bạn',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _acceptRequest(request['id'] as int),
                  icon: const Icon(Icons.check_circle, color: Colors.yellow),
                ),
                IconButton(
                  onPressed: () => _deleteRequest(
                    request['id'] as int,
                    'Đã từ chối lời mời',
                  ),
                  icon: const Icon(Icons.cancel, color: Colors.white54),
                ),
              ],
            ),
          ),
        for (final request in outgoingRequests)
          _RequestTile(
            request: request,
            label: 'Đang chờ đồng ý',
            trailing: IconButton(
              onPressed: () => _deleteRequest(
                request['id'] as int,
                'Đã hủy lời mời',
              ),
              icon: const Icon(Icons.close, color: Colors.white54),
            ),
          ),
      ],
    );
  }

  Widget _buildShareTile({
    required IconData icon,
    required String title,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: Colors.white54,
          ),
        ],
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final Map<String, dynamic> request;
  final String label;
  final Widget trailing;

  const _RequestTile({
    required this.request,
    required this.label,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: CircleAvatar(
        radius: 22,
        backgroundImage: NetworkImage(request['avatar'].toString()),
      ),
      title: Text(
        request['name'].toString(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.55),
          fontSize: 13,
        ),
      ),
      trailing: trailing,
    );
  }
}

class _FriendAppIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;

  const _FriendAppIcon({
    required this.icon,
    required this.label,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: bgColor,
          child: Icon(icon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
