// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

class PickedMedia {
  final String dataUrl;
  final String mediaType;

  const PickedMedia({
    required this.dataUrl,
    required this.mediaType,
  });
}

Future<PickedMedia?> pickMediaFromDevice({double maxVideoSeconds = 3}) {
  final completer = Completer<PickedMedia?>();
  final input = html.FileUploadInputElement()
    ..accept = 'image/*,video/*'
    ..style.display = 'none';

  html.document.body?.append(input);

  input.onChange.first.then((_) async {
    final files = input.files;
    if (files == null || files.isEmpty) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    final file = files.first;
    final isVideo = file.type.startsWith('video/');
    if (isVideo) {
      final ok = await _isVideoDurationAllowed(file, maxVideoSeconds);
      if (!ok) {
        input.remove();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
    }

    final reader = html.FileReader();
    reader.onLoad.first.then((_) {
      input.remove();
      if (!completer.isCompleted) {
        completer.complete(
          PickedMedia(
            dataUrl: reader.result?.toString() ?? '',
            mediaType: isVideo ? 'video' : 'image',
          ),
        );
      }
    });
    reader.onError.first.then((_) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
    });
    reader.readAsDataUrl(file);
  });

  input.click();
  return completer.future;
}

Future<bool> _isVideoDurationAllowed(html.File file, double maxSeconds) {
  final completer = Completer<bool>();
  final video = html.VideoElement();
  final url = html.Url.createObjectUrl(file);
  video.preload = 'metadata';
  video.src = url;
  video.onLoadedMetadata.first.then((_) {
    html.Url.revokeObjectUrl(url);
    completer.complete(video.duration <= maxSeconds + 0.08);
  });
  video.onError.first.then((_) {
    html.Url.revokeObjectUrl(url);
    completer.complete(false);
  });
  return completer.future;
}
