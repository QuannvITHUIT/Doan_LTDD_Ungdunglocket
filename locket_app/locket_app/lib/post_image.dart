import 'dart:convert';

import 'package:flutter/material.dart';

class PostImage extends StatelessWidget {
  final String image;
  final BoxFit fit;

  const PostImage({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (image.startsWith('data:image')) {
      final commaIndex = image.indexOf(',');
      if (commaIndex != -1) {
        final bytes = base64Decode(image.substring(commaIndex + 1));
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: _errorBuilder,
        );
      }
    }

    return Image.network(
      image,
      fit: fit,
      errorBuilder: _errorBuilder,
    );
  }

  Widget _errorBuilder(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return Container(
      color: Colors.grey.shade900,
      alignment: Alignment.center,
      child: const Icon(
        Icons.broken_image,
        color: Colors.white54,
        size: 42,
      ),
    );
  }
}
