/// Selects explicit AVC/AAC codecs for MP4 instead of browser defaults, which
/// may use codecs that desktop editors cannot import. WebM stays a fallback;
/// changing its extension would not convert it to MP4.
String selectRecordingMimeType({
  required bool hasAudio,
  required bool Function(String) isTypeSupported,
}) {
  final audioCodec = hasAudio ? ',mp4a.40.2' : '';
  final candidates = [
    'video/mp4;codecs=avc1.424028$audioCodec',
    'video/mp4;codecs=avc1.42E01E$audioCodec',
    'video/mp4;codecs=avc1$audioCodec',
    if (hasAudio) ...[
      'video/webm;codecs=vp9,opus',
      'video/webm;codecs=vp8,opus',
    ] else ...[
      'video/webm;codecs=vp9',
      'video/webm;codecs=vp8',
    ],
    'video/webm',
  ];

  return candidates.firstWhere(
    isTypeSupported,
    orElse: () => throw UnsupportedError('No supported recording codec'),
  );
}
