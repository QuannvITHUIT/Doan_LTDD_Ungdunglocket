// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

Future<String?> pickImageFromDevice() {
  final completer = Completer<String?>();
  final input = html.FileUploadInputElement()
    ..accept = 'image/*'
    ..style.display = 'none';

  html.document.body?.append(input);

  input.onChange.first.then((_) {
    final files = input.files;
    if (files == null || files.isEmpty) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    final reader = html.FileReader();
    reader.onLoad.first.then((_) {
      input.remove();
      if (!completer.isCompleted) {
        completer.complete(reader.result?.toString());
      }
    });
    reader.onError.first.then((_) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
    });
    reader.readAsDataUrl(files.first);
  });

  input.click();
  return completer.future;
}
