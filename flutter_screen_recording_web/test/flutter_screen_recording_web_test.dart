@TestOn('browser')
library flutter_screen_recording_web_test;

import 'dart:async';
import 'dart:html';
import 'dart:js';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_screen_recording_web/flutter_screen_recording_web.dart';

void main() {
  late CanvasElement canvas;
  late dynamic originalCapture;
  late WebFlutterScreenRecording plugin;
  late StreamSubscription<MouseEvent> downloadListener;
  String? downloadUrl;
  String? downloadName;

  setUp(() {
    canvas = CanvasElement(width: 320, height: 240)..id = 'recording-test-canvas';
    document.body!.append(canvas);
    canvas.context2D
      ..fillStyle = 'red'
      ..fillRect(0, 0, 320, 240);
    final devices = context['navigator']['mediaDevices'] as JsObject;
    originalCapture = devices['getDisplayMedia'];
    devices['getDisplayMedia'] =
        JsObject(context['Function'], ['return Promise.resolve(document.getElementById("recording-test-canvas").captureStream(30));']);
    plugin = WebFlutterScreenRecording();
    downloadUrl = null;
    downloadName = null;
    downloadListener = document.onClick.listen((event) {
      final target = event.target;
      if (target is AnchorElement && target.hasAttribute('download')) {
        event.preventDefault();
        downloadUrl = target.href;
        downloadName = target.download;
      }
    });
  });

  tearDown(() async {
    if (plugin.mediaRecorder != null) {
      await plugin.stopRecordScreen.timeout(const Duration(seconds: 5));
    }
    context['navigator']['mediaDevices']['getDisplayMedia'] = originalCapture;
    canvas.remove();
    await downloadListener.cancel();
  });

  Future<void> recordChunk(String colour) async {
    final previousCount = plugin.recordedChunks.length;
    var frame = 0;
    final animation = Timer.periodic(const Duration(milliseconds: 30), (_) {
      canvas.context2D
        ..fillStyle = colour
        ..fillRect(0, 0, 320, 240)
        ..fillStyle = 'white'
        ..fillRect((frame++ % 300), 200, 20, 20);
    });
    try {
      // MP4 encoders may emit empty chunks until the next fragment/keyframe.
      for (var attempt = 0; attempt < 40; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        final available = Completer<void>();
        void onData(Event event) {
          if (!available.isCompleted) available.complete();
        }

        final recorder = plugin.mediaRecorder!;
        recorder.addEventListener('dataavailable', onData);
        try {
          recorder.requestData();
          await available.future.timeout(const Duration(seconds: 5));
        } finally {
          recorder.removeEventListener('dataavailable', onData);
        }
        if (plugin.recordedChunks.length > previousCount) return;
      }
      fail('The encoder returned no nonempty fragment');
    } finally {
      animation.cancel();
    }
  }

  test('download includes every chunk and is decodable', () async {
    expect(await plugin.startRecordScreen('animation.webm').timeout(const Duration(seconds: 5)), isTrue);
    print('Recording format: ${plugin.mimeType}');
    await recordChunk('green');
    expect(plugin.recordedChunks, isNotEmpty);
    final minimumSize = plugin.recordedChunks.fold<int>(0, (total, chunk) => total + chunk.size);
    canvas.context2D
      ..fillStyle = 'blue'
      ..fillRect(0, 0, 320, 240);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final type = plugin.mimeType!;
    final stopping = plugin.stopRecordScreen;
    expect(identical(stopping, plugin.stopRecordScreen), isTrue);
    final name = await stopping.timeout(const Duration(seconds: 5));
    expect(name, type.startsWith('video/mp4') ? 'animation.mp4' : 'animation.webm');
    expect(downloadName, name);
    expect(plugin.stream, isNull);
    expect(plugin.recordedChunks, isEmpty);
    final response = await HttpRequest.request(downloadUrl!, responseType: 'blob');
    final blob = response.response as Blob;
    expect(blob.size, greaterThan(minimumSize), reason: 'The final fragment must be appended to the earlier data');
    final url = Url.createObjectUrl(blob);
    final video = VideoElement()..muted = true;
    document.body!.append(video);
    try {
      final loaded = video.onLoadedData.first;
      video.src = url;
      video.load();
      await loaded.timeout(const Duration(seconds: 10));
      expect(video.videoWidth, 320);
      expect(video.videoHeight, 240);
      await video.play();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      video.pause();
      final preview = CanvasElement(width: 320, height: 240);
      preview.context2D.drawImage(video, 0, 0);
      final pixel = preview.context2D.getImageData(20, 20, 1, 1).data;
      expect(pixel[0] + pixel[1] + pixel[2], greaterThan(40), reason: 'The decoded animation must contain colour instead of black');
    } finally {
      video.remove();
      video.removeAttribute('src');
      video.load();
      Url.revokeObjectUrl(url);
    }
  });

  test('browser stop finalizes once and next recording starts empty', () async {
    expect(await plugin.startRecordScreen('first'), isTrue);
    expect(await plugin.startRecordScreen('duplicate'), isFalse);
    await recordChunk('green');
    final recorder = plugin.mediaRecorder!;
    final stopped = Completer<void>();
    recorder.addEventListener('stop', (_) => stopped.complete());
    plugin.stream!.getVideoTracks().first.dispatchEvent(Event('ended'));
    await stopped.future.timeout(const Duration(seconds: 5));
    final firstName = await plugin.stopRecordScreen;
    expect(firstName, startsWith('first.'));
    expect(downloadName, firstName);
    expect(plugin.recordedChunks, isEmpty);

    expect(await plugin.startRecordScreen('second'), isTrue);
    expect(plugin.recordedChunks, isEmpty);
    await recordChunk('red');
    expect(await plugin.stopRecordScreen, startsWith('second.'));
  });

  test('stop without recording reports a state error', () async {
    await expectLater(plugin.stopRecordScreen, throwsStateError);
  });
}
