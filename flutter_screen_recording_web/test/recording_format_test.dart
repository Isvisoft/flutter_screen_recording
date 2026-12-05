import 'package:flutter_screen_recording_web/src/recording_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('prefers explicit H.264 over generic MP4 and WebM', () {
    final tried = <String>[];
    final selected = selectRecordingMimeType(
      hasAudio: false,
      isTypeSupported: (type) {
        tried.add(type);
        return true;
      },
    );
    expect(selected, 'video/mp4;codecs=avc1.424028');
    expect(tried, [selected]);
  });

  test('requires AAC for MP4 with audio', () {
    final tried = <String>[];
    final selected = selectRecordingMimeType(
      hasAudio: true,
      isTypeSupported: (type) {
        tried.add(type);
        return type == 'video/mp4;codecs=avc1,mp4a.40.2';
      },
    );
    expect(selected, 'video/mp4;codecs=avc1,mp4a.40.2');
    expect(tried.every((type) => type.endsWith(',mp4a.40.2')), isTrue);
  });

  for (final hasAudio in [false, true]) {
    test('falls back to WebM without guessing MP4 codecs (audio=$hasAudio)', () {
      final selected = selectRecordingMimeType(
        hasAudio: hasAudio,
        isTypeSupported: (type) => type == 'video/mp4' || type.startsWith('video/webm;codecs=vp8'),
      );
      expect(selected, hasAudio ? 'video/webm;codecs=vp8,opus' : 'video/webm;codecs=vp8');
    });
  }

  test('does not silently select an unsupported format', () {
    expect(
      () => selectRecordingMimeType(
        hasAudio: false,
        isTypeSupported: (_) => false,
      ),
      throwsUnsupportedError,
    );
  });
}
