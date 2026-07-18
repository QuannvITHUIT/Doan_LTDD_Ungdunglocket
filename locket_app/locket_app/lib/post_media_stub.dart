import 'package:flutter/material.dart';

import 'post_image.dart';

class PostMedia extends StatelessWidget {
  final String media;
  final String mediaType;
  final BoxFit fit;

  const PostMedia({
    super.key,
    required this.media,
    this.mediaType = 'image',
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (mediaType == 'video') {
      return Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: const Icon(
          Icons.play_circle_fill_rounded,
          color: Colors.white70,
          size: 58,
        ),
      );
    }
    return PostImage(image: media, fit: fit);
  }
}
