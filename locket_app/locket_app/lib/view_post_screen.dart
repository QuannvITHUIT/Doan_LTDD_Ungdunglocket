import 'package:flutter/material.dart';

import 'post_media.dart';

class ViewPostScreen extends StatelessWidget {
  final Map post;

  const ViewPostScreen({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final image = post['image']?.toString() ?? '';
    final mediaType = post['mediaType']?.toString() ?? 'image';
    final avatar = post['avatar']?.toString() ?? '';
    final author = post['name']?.toString() ?? 'Bạn bè';
    final caption = post['caption']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: PostMedia(media: image, mediaType: mediaType),
          ),
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
                Row(
                  children: [
                    Text(
                      author,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleAvatar(
                      backgroundColor: Colors.white24,
                      backgroundImage:
                          avatar.isEmpty ? null : NetworkImage(avatar),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 200,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Text(
                  caption.isEmpty ? 'Ảnh mới' : caption,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Lịch sử',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: TextField(
                      style: TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Gửi tin nhắn...',
                        hintStyle: TextStyle(color: Colors.white70),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  Icon(Icons.emoji_emotions, color: Colors.white),
                  SizedBox(width: 10),
                  Icon(Icons.local_fire_department, color: Colors.orange),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
