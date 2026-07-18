import 'package:flutter/material.dart';

import 'api_service.dart';
import 'browser_camera_capture.dart';
import 'post_media.dart';

class CapturedPhotoScreen extends StatefulWidget {
  final String media;
  final String mediaType;

  const CapturedPhotoScreen({
    super.key,
    required this.media,
    this.mediaType = 'image',
  });

  @override
  State<CapturedPhotoScreen> createState() => _CapturedPhotoScreenState();
}

class _CapturedPhotoScreenState extends State<CapturedPhotoScreen> {
  final TextEditingController messageController = TextEditingController();
  bool isSending = false;

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      await ApiService.createPost(
        image: widget.media,
        mediaType: widget.mediaType,
        caption: messageController.text.trim(),
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isSending = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.mediaType == 'video'
                ? 'Không thể lưu video vào database'
                : 'Không thể lưu ảnh vào database',
          ),
        ),
      );
    }
  }

  Future<void> _saveFile() async {
    final saved = await saveCapturedImageToFile(widget.media);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? (widget.mediaType == 'video'
                  ? 'Đã lưu video về file'
                  : 'Đã lưu ảnh về file')
              : 'Chưa hỗ trợ lưu file',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF111111),
                      Colors.black,
                      Color(0xFF111111),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 22,
              left: 0,
              right: 0,
              child: const Center(
                child: Text(
                  'Gửi đến...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 24,
              child: IconButton(
                onPressed: _saveFile,
                icon: const Icon(
                  Icons.file_download_outlined,
                  color: Colors.white70,
                  size: 34,
                ),
              ),
            ),
            Positioned.fill(
              top: 92,
              bottom: 36,
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(
                          maxWidth: 560,
                          maxHeight: 680,
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 22),
                        child: AspectRatio(
                          aspectRatio: 0.76,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(34),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                PostMedia(
                                  media: widget.media,
                                  mediaType: widget.mediaType,
                                ),
                                Positioned(
                                  left: 18,
                                  right: 18,
                                  bottom: 18,
                                  child: Center(
                                    child: SizedBox(
                                      width: 360,
                                      child: TextField(
                                        controller: messageController,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          hintText: 'Thêm một tin nhắn',
                                          hintStyle: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                          filled: true,
                                          fillColor: Colors.black
                                              .withValues(alpha: 0.68),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 11,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            borderSide: BorderSide.none,
                                          ),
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
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context, false),
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 58,
                        ),
                      ),
                      GestureDetector(
                        onTap: _send,
                        child: Container(
                          width: 108,
                          height: 108,
                          decoration: const BoxDecoration(
                            color: Color(0xFF444444),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: isSending
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Icon(
                                    Icons.send_rounded,
                                    color: Colors.white,
                                    size: 52,
                                  ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(
                          Icons.add_reaction_outlined,
                          color: Colors.white,
                          size: 54,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
