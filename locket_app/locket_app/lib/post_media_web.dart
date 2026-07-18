// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

import 'post_image.dart';

class PostMedia extends StatefulWidget {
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
  State<PostMedia> createState() => _PostMediaState();
}

class _PostMediaState extends State<PostMedia> {
  late String viewType;

  @override
  void initState() {
    super.initState();
    viewType = 'post-video-${DateTime.now().microsecondsSinceEpoch}';
    if (widget.mediaType == 'video') {
      _registerVideo();
    }
  }

  void _registerVideo() {
    final video = html.VideoElement()
      ..src = widget.media
      ..autoplay = true
      ..loop = true
      ..muted = true
      ..controls = false
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.border = '0';
    video.setAttribute('playsinline', 'true');

    ui_web.platformViewRegistry.registerViewFactory(viewType, (_) => video);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mediaType != 'video') {
      return PostImage(image: widget.media, fit: widget.fit);
    }
    return HtmlElementView(viewType: viewType);
  }
}
