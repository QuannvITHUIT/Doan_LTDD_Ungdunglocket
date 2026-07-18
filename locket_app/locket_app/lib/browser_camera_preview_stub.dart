import 'package:flutter/material.dart';

class BrowserCameraPreview extends StatelessWidget {
  final double zoom;

  const BrowserCameraPreview({
    super.key,
    this.zoom = 1,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Camera web không khả dụng trên nền tảng này',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white70),
      ),
    );
  }
}
