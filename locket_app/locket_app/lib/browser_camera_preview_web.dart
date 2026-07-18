// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

import 'browser_camera_capture_web.dart';

class BrowserCameraPreview extends StatefulWidget {
  final double zoom;

  const BrowserCameraPreview({
    super.key,
    this.zoom = 1,
  });

  @override
  State<BrowserCameraPreview> createState() => _BrowserCameraPreviewState();
}

class _BrowserCameraPreviewState extends State<BrowserCameraPreview> {
  late final String viewType;
  html.VideoElement? videoElement;
  html.MediaStream? stream;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    viewType = 'browser-camera-${DateTime.now().microsecondsSinceEpoch}';
    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final mediaStream = await html.window.navigator.mediaDevices?.getUserMedia({
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        },
        'audio': false,
      });

      if (mediaStream == null) {
        throw StateError('Browser không trả về camera stream');
      }

      final video = html.VideoElement()
        ..autoplay = true
        ..muted = true
        ..srcObject = mediaStream
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.transformOrigin = 'center center'
        ..style.border = '0';
      _applyZoom(video);
      video.setAttribute('playsinline', 'true');

      ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
        return video;
      });

      if (!mounted) {
        mediaStream.getTracks().forEach((track) => track.stop());
        return;
      }

      setState(() {
        stream = mediaStream;
        videoElement = video;
        errorMessage = null;
      });
      setActiveBrowserCameraVideo(video);
      setActiveBrowserCameraStream(mediaStream);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage =
            'Chrome không mở được webcam qua getUserMedia. Hãy đóng tab/popup camera khác rồi refresh.';
      });
    }
  }

  @override
  void didUpdateWidget(covariant BrowserCameraPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.zoom != widget.zoom && videoElement != null) {
      _applyZoom(videoElement!);
    }
  }

  void _applyZoom(html.VideoElement video) {
    final zoom = widget.zoom.clamp(1, 4).toDouble();
    video.style.transform = 'scale($zoom)';
    setBrowserCameraCaptureZoom(zoom);
  }

  @override
  void dispose() {
    stream?.getTracks().forEach((track) => track.stop());
    videoElement?.srcObject = null;
    setActiveBrowserCameraVideo(null);
    setActiveBrowserCameraStream(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    if (videoElement == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.yellow),
      );
    }

    return HtmlElementView(viewType: viewType);
  }
}
