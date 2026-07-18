// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

html.VideoElement? _activeVideoElement;
html.MediaStream? _activeStream;
html.MediaRecorder? _activeRecorder;
List<html.Blob> _recordedChunks = [];
double _browserCameraZoom = 1;

void setActiveBrowserCameraVideo(html.VideoElement? videoElement) {
  _activeVideoElement = videoElement;
}

void setActiveBrowserCameraStream(html.MediaStream? stream) {
  _activeStream = stream;
}

void setBrowserCameraCaptureZoom(double zoom) {
  _browserCameraZoom = zoom.clamp(1, 4).toDouble();
}

Future<String?> captureBrowserCameraImage() async {
  final video = _activeVideoElement;
  if (video == null || video.videoWidth == 0 || video.videoHeight == 0) {
    return null;
  }

  final zoom = _browserCameraZoom;
  final sourceWidth = video.videoWidth / zoom;
  final sourceHeight = video.videoHeight / zoom;
  final sourceX = (video.videoWidth - sourceWidth) / 2;
  final sourceY = (video.videoHeight - sourceHeight) / 2;
  final canvas = html.CanvasElement(
    width: video.videoWidth,
    height: video.videoHeight,
  );
  final context = canvas.context2D;
  context.drawImageScaledFromSource(
    video,
    sourceX,
    sourceY,
    sourceWidth,
    sourceHeight,
    0,
    0,
    video.videoWidth.toDouble(),
    video.videoHeight.toDouble(),
  );
  return canvas.toDataUrl('image/jpeg', 0.88);
}

Future<bool> startBrowserCameraVideoRecording() async {
  final stream = _activeStream;
  if (stream == null || _activeRecorder != null) return false;

  _recordedChunks = [];
  final recorder = html.MediaRecorder(stream, {'mimeType': 'video/webm'});
  _activeRecorder = recorder;

  recorder.addEventListener('dataavailable', (event) {
    final blobEvent = event as html.BlobEvent;
    final data = blobEvent.data;
    if (data != null && data.size > 0) {
      _recordedChunks.add(data);
    }
  });

  recorder.start();
  return true;
}

Future<String?> stopBrowserCameraVideoRecording() async {
  final recorder = _activeRecorder;
  if (recorder == null) return null;

  final completer = Completer<String?>();
  recorder.addEventListener('stop', (_) {
    final blob = html.Blob(_recordedChunks, 'video/webm');
    final reader = html.FileReader();
    reader.onLoad.first.then((_) {
      _activeRecorder = null;
      _recordedChunks = [];
      completer.complete(reader.result?.toString());
    });
    reader.onError.first.then((_) {
      _activeRecorder = null;
      _recordedChunks = [];
      completer.complete(null);
    });
    reader.readAsDataUrl(blob);
  });
  recorder.stop();
  return completer.future;
}

Future<bool> saveCapturedImageToFile(String image) async {
  final extension = _fileExtensionForDataUrl(image);
  final anchor = html.AnchorElement(href: image)
    ..download =
        'locket-${DateTime.now().millisecondsSinceEpoch}.$extension'
    ..style.display = 'none';

  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  return true;
}

String _fileExtensionForDataUrl(String dataUrl) {
  if (dataUrl.startsWith('data:video/webm')) return 'webm';
  if (dataUrl.startsWith('data:video/mp4')) return 'mp4';
  if (dataUrl.startsWith('data:video/quicktime')) return 'mov';
  if (dataUrl.startsWith('data:image/png')) return 'png';
  if (dataUrl.startsWith('data:image/webp')) return 'webp';
  return dataUrl.startsWith('data:video') ? 'webm' : 'jpg';
}
