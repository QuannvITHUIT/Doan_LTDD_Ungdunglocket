class PickedMedia {
  final String dataUrl;
  final String mediaType;

  const PickedMedia({
    required this.dataUrl,
    required this.mediaType,
  });
}

Future<PickedMedia?> pickMediaFromDevice({double maxVideoSeconds = 3}) async {
  return null;
}
