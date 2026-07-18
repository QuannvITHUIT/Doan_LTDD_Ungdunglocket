import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api_service.dart';
import 'browser_camera_capture.dart';
import 'browser_camera_preview.dart';
import 'captured_photo_screen.dart';
import 'friends_screen.dart';
import 'history_grid_screen.dart';
import 'history_screen.dart';
import 'media_file_picker.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> posts = [];
  List<CameraDescription> cameras = [];
  Map<String, dynamic>? user;
  CameraController? cameraController;
  int currentIndex = 0;
  int cameraIndex = 0;
  int friendCount = 0;
  bool isLoading = true;
  bool isCameraLoading = true;
  bool isFlashOn = false;
  bool isRecordingVideo = false;
  double cameraZoom = 1;
  double minCameraZoom = 1;
  double maxCameraZoom = 3;
  String? cameraError;

  @override
  void initState() {
    super.initState();
    _loadData();
    if (!kIsWeb) {
      _initializeCamera();
    } else {
      isCameraLoading = false;
    }
  }

  @override
  void dispose() {
    cameraController?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.me(),
        ApiService.posts(),
      ]);

      if (!mounted) return;
      setState(() {
        user = results[0] as Map<String, dynamic>;
        posts = results[1] as List<Map<String, dynamic>>;
        friendCount = user?['friendCount'] as int? ?? 0;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể tải dữ liệu từ backend')),
      );
    }
  }

  Future<void> _initializeCamera([int selectedIndex = 0]) async {
    setState(() {
      isCameraLoading = true;
      cameraError = null;
    });

    try {
      final deviceCameras = await availableCameras();

      if (deviceCameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          cameras = [];
          cameraController = null;
          isCameraLoading = false;
          cameraError = 'Không tìm thấy camera trên thiết bị';
        });
        return;
      }

      await cameraController?.dispose();
      cameraController = null;

      CameraException? lastCameraError;
      Object? lastOtherError;
      final startIndex =
          selectedIndex.clamp(0, deviceCameras.length - 1).toInt();

      for (var offset = 0; offset < deviceCameras.length; offset++) {
        final nextIndex = (startIndex + offset) % deviceCameras.length;
        final controller = CameraController(
          deviceCameras[nextIndex],
          ResolutionPreset.medium,
          enableAudio: false,
        );

        try {
          await controller.initialize();

          if (!mounted) {
            await controller.dispose();
            return;
          }

          setState(() {
            cameras = deviceCameras;
            cameraController = controller;
            cameraIndex = nextIndex;
            cameraZoom = 1;
            minCameraZoom = 1;
            maxCameraZoom = 3;
            isCameraLoading = false;
          });
          await _loadCameraZoomRange(controller);
          return;
        } on CameraException catch (error) {
          lastCameraError = error;
          await controller.dispose();
        } catch (error) {
          lastOtherError = error;
          await controller.dispose();
        }
      }

      if (!mounted) return;
      setState(() {
        cameras = deviceCameras;
        cameraController = null;
        isCameraLoading = false;
        cameraError = lastCameraError != null
            ? _cameraErrorMessage(lastCameraError)
            : 'Không thể mở camera: $lastOtherError';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        cameraController = null;
        isCameraLoading = false;
        cameraError = 'Không thể lấy danh sách camera: $error';
      });
    }
  }

  Future<void> _loadCameraZoomRange(CameraController controller) async {
    try {
      final minZoom = await controller.getMinZoomLevel();
      final maxZoom = await controller.getMaxZoomLevel();
      if (!mounted || cameraController != controller) return;
      setState(() {
        minCameraZoom = minZoom;
        maxCameraZoom = maxZoom.clamp(minZoom, 3).toDouble();
        cameraZoom = minZoom;
      });
      await controller.setZoomLevel(minZoom);
    } catch (_) {
      if (!mounted || cameraController != controller) return;
      setState(() {
        minCameraZoom = 1;
        maxCameraZoom = 3;
        cameraZoom = 1;
      });
    }
  }

  String _cameraErrorMessage(CameraException error) {
    final code = error.code.toLowerCase();
    final description = error.description;

    if (code.contains('permission') || code.contains('access')) {
      return 'Chrome hoặc hệ điều hành chưa cấp quyền camera cho app.';
    }

    if (code.contains('notreadable')) {
      return 'Chrome không đọc được webcam. Hãy đóng bảng quyền camera, kiểm tra Windows Settings > Privacy & security > Camera, rồi bấm Thử lại.';
    }

    if (code.contains('busy')) {
      return 'Camera đang bận. Hãy đóng popup Camera của Chrome hoặc tab Chrome khác rồi bấm Thử lại.';
    }

    if (code.contains('notfound') || code.contains('not_found')) {
      return 'Không tìm thấy camera trên thiết bị.';
    }

    if (description == null || description.isEmpty) {
      return 'Không thể mở camera (${error.code}).';
    }

    return 'Không thể mở camera (${error.code}): $description';
  }

  Future<void> _takePhoto() async {
    if (kIsWeb) {
      final image = await captureBrowserCameraImage();
      if (image == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Camera web chưa sẵn sàng')),
        );
        return;
      }

      await _openCapturedPreview(image);
      return;
    }

    final controller = cameraController;

    if (controller == null || !controller.value.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera chưa sẵn sàng')),
      );
      return;
    }

    if (controller.value.isTakingPicture) return;

    try {
      final photo = await controller.takePicture();
      final bytes = await photo.readAsBytes();
      final image = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      await _openCapturedPreview(image);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể chụp ảnh')),
      );
    }
  }

  Future<void> _openCapturedPreview(
    String media, {
    String mediaType = 'image',
  }) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CapturedPhotoScreen(
          media: media,
          mediaType: mediaType,
        ),
      ),
    );

    if (saved == true) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mediaType == 'video'
                ? 'Đã lưu video vào lịch sử'
                : 'Đã lưu ảnh vào lịch sử',
          ),
        ),
      );
    }
  }

  Future<void> _pickImageFromDevice() async {
    final media = await pickMediaFromDevice(maxVideoSeconds: 3);
    if (media == null || media.dataUrl.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa chọn file hoặc video dài hơn 3 giây'),
        ),
      );
      return;
    }

    await _openCapturedPreview(media.dataUrl, mediaType: media.mediaType);
  }

  Future<void> _startVideoRecording() async {
    if (!kIsWeb || isRecordingVideo) return;
    final started = await startBrowserCameraVideoRecording();
    if (!started || !mounted) return;

    setState(() {
      isRecordingVideo = true;
    });

    Timer(const Duration(seconds: 3), () {
      if (mounted && isRecordingVideo) {
        _stopVideoRecording();
      }
    });
  }

  Future<void> _stopVideoRecording() async {
    if (!isRecordingVideo) return;
    setState(() {
      isRecordingVideo = false;
    });

    final video = await stopBrowserCameraVideoRecording();
    if (video == null || video.isEmpty) return;
    await _openCapturedPreview(video, mediaType: 'video');
  }

  Future<void> _switchCamera() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đổi camera trên web sẽ được thêm sau'),
        ),
      );
      return;
    }

    if (cameras.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thiết bị chỉ có một camera')),
      );
      return;
    }

    await _initializeCamera((cameraIndex + 1) % cameras.length);
  }

  Future<void> _toggleFlash() async {
    final nextFlashState = !isFlashOn;

    if (kIsWeb) {
      setState(() {
        isFlashOn = nextFlashState;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
        SnackBar(
          content: Text(
            nextFlashState
                ? 'Đã bật flash giả lập trên web'
                : 'Đã tắt flash',
          ),
        ),
      );
      return;
    }

    final controller = cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      await controller.setFlashMode(
        nextFlashState ? FlashMode.torch : FlashMode.off,
      );
      if (!mounted) return;
      setState(() {
        isFlashOn = nextFlashState;
      });
    } on CameraException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Camera này không hỗ trợ flash')),
        );
    }
  }

  Future<void> _setCameraZoom(double zoom) async {
    final nextZoom = zoom.clamp(minCameraZoom, maxCameraZoom).toDouble();

    setState(() {
      cameraZoom = nextZoom;
    });

    if (kIsWeb) return;

    final controller = cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      await controller.setZoomLevel(nextZoom);
    } on CameraException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể zoom camera')),
      );
    }
  }

  Future<void> _cycleCameraZoom() async {
    final nextZoom = cameraZoom >= 3 ? 1.0 : cameraZoom.floorToDouble() + 1;
    await _setCameraZoom(nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final post = posts.isNotEmpty ? posts[currentIndex] : null;
    final avatar = user?['avatar']?.toString() ??
        post?['avatar']?.toString() ??
        'https://i.pravatar.cc/200?img=12';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 10,
              left: 14,
              right: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: _toggleFlash,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isFlashOn
                            ? const Color(0xFFE8B63E)
                            : Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFlashOn ? Icons.flash_on : Icons.flash_off,
                        color: isFlashOn ? Colors.black : Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FriendsScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.group, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            '$friendCount người bạn',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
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
                      radius: 21,
                      backgroundColor: Colors.white12,
                      backgroundImage: NetworkImage(avatar),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 88,
              left: 40,
              right: 40,
              child: Container(
                height: size.height * 0.48,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(34),
                ),
                clipBehavior: Clip.antiAlias,
                child: _buildCameraPreview(),
              ),
            ),
            Positioned(
              bottom: 190,
              left: 34,
              child: GestureDetector(
                onTap: _pickImageFromDevice,
                child: const Icon(
                  Icons.image_outlined,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
            Positioned(
              bottom: 158,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _takePhoto,
                  onLongPressStart: (_) => _startVideoRecording(),
                  onLongPressEnd: (_) => _stopVideoRecording(),
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE8B63E),
                        width: 4,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: isRecordingVideo
                              ? Colors.red
                              : const Color(0xFFEAEAEA),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 190,
              right: 34,
              child: GestureDetector(
                onTap: _switchCamera,
                child: const Icon(
                  Icons.cameraswitch_outlined,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
            Positioned(
              bottom: 118,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HistoryScreen(),
                      ),
                    ).then((_) => _loadData());
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.amber,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundImage: NetworkImage(
                            post?['avatar']?.toString() ?? avatar,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Lịch sử',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.white,
                        size: 22,
                      ),
                    ],
                  ),
                ),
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
                    color: const Color(0xFF111111),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildBottomIcon(
                        icon: Icons.grid_view_rounded,
                        isActive: false,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HistoryGridScreen(),
                            ),
                          );
                        },
                      ),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: _buildBottomIcon(
                          icon: Icons.home_filled,
                          isActive: true,
                          onTap: () {},
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _buildBottomIcon(
                            icon: Icons.chat_bubble,
                            isActive: false,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MessagesScreen(),
                                ),
                              );
                            },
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
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (kIsWeb) {
      return Stack(
        fit: StackFit.expand,
        children: [
          BrowserCameraPreview(zoom: cameraZoom),
          Container(color: Colors.black.withValues(alpha: 0.12)),
          Positioned(
            top: 18,
            left: 18,
            child: Icon(
              isFlashOn ? Icons.flash_on : Icons.flash_off,
              color: isFlashOn ? const Color(0xFFE8B63E) : Colors.white,
              size: 18,
            ),
          ),
          Positioned(
            top: 18,
            right: 18,
            child: _ZoomPill(
              zoom: cameraZoom,
              onTap: _cycleCameraZoom,
            ),
          ),
          if (isFlashOn)
            IgnorePointer(
              child: Container(color: Colors.white.withValues(alpha: 0.08)),
            ),
        ],
      );
    }

    if (isCameraLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.yellow),
      );
    }

    final controller = cameraController;
    if (cameraError != null ||
        controller == null ||
        !controller.value.isInitialized) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  cameraError ?? 'Camera chưa sẵn sàng',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _initializeCamera,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    final previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return const Center(
        child: Text(
          'Camera chưa sẵn sàng',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewSize.height,
            height: previewSize.width,
            child: CameraPreview(controller),
          ),
        ),
        Container(color: Colors.black.withValues(alpha: 0.12)),
        Positioned(
          top: 18,
          left: 18,
          child: Icon(
            isFlashOn ? Icons.flash_on : Icons.flash_off,
            color: isFlashOn ? const Color(0xFFE8B63E) : Colors.white,
            size: 18,
          ),
        ),
        Positioned(
          top: 18,
          right: 18,
          child: _ZoomPill(
            zoom: cameraZoom,
            onTap: _cycleCameraZoom,
          ),
        ),
      ],
    );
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

class _ZoomPill extends StatelessWidget {
  final double zoom;
  final VoidCallback onTap;

  const _ZoomPill({
    required this.zoom,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        constraints: const BoxConstraints(minWidth: 54),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.46),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Text(
          '${zoom.round()}x',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.95),
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
