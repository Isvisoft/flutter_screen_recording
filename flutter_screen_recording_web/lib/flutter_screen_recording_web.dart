library flutter_screen_recording_web;

import 'dart:async';
import 'dart:html';

import 'interop/get_display_media.dart';
import 'src/recording_format.dart';

import 'package:flutter_screen_recording_platform_interface/flutter_screen_recording_platform_interface.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

class WebFlutterScreenRecording extends FlutterScreenRecordingPlatform {
  MediaStream? stream;
  String? name;
  MediaRecorder? mediaRecorder;
  final List<Blob> recordedChunks = [];
  String? mimeType;
  Completer<String>? _recordingComplete;
  bool _isStarting = false;

  static registerWith(Registrar registrar) {
    FlutterScreenRecordingPlatform.instance = WebFlutterScreenRecording();
  }

  @override
  Future<bool> startRecordScreen(
    String name, {
    String notificationTitle = "",
    String notificationMessage = "",
  }) async {
    return _record(name, false);
  }

  @override
  Future<bool> startRecordScreenAndAudio(
    String name, {
    String notificationTitle = "",
    String notificationMessage = "",
  }) async {
    return _record(name, true);
  }

  Future<bool> _record(String name, bool recordAudio) async {
    if (_isStarting || stream != null) return false;
    _isStarting = true;
    MediaStream? audioStream;
    try {
      recordedChunks.clear();
      mimeType = null;
      _recordingComplete = null;

      final captureOptions = [
        {
          "video": {
            "displaySurface": 'browser',
          },
          "preferCurrentTab": true,
          "selfBrowserSurface": 'include',
          "surfaceSwitching": 'include',
        },
        {
          "video": {
            "displaySurface": 'browser',
          },
          "preferCurrentTab": true,
          "selfBrowserSurface": 'include',
        },
      ];

      for (var i = 0; i < captureOptions.length; i++) {
        try {
          stream = await navigator.getDisplayMedia(captureOptions[i]);
          break;
        } catch (e) {
          if (i == captureOptions.length - 1) {
            rethrow;
          }
        }
      }

      if (recordAudio) {
        audioStream = await navigator.getUserMedia({"audio": true});
        if (audioStream.getAudioTracks().isNotEmpty) {
          stream!.addTrack(audioStream.getAudioTracks()[0]);
        }
      }

      this.name = name;
      final selectedMimeType = selectRecordingMimeType(
        hasAudio: stream!.getAudioTracks().isNotEmpty,
        isTypeSupported: MediaRecorder.isTypeSupported,
      );

      final recorder = MediaRecorder(stream!, {'mimeType': selectedMimeType});
      mediaRecorder = recorder;
      mimeType = recorder.mimeType ?? selectedMimeType;
      _recordingComplete = Completer<String>();

      recorder.addEventListener('dataavailable', (Event event) {
        final chunk = (event as BlobEvent).data;
        if (chunk != null && chunk.size > 0) recordedChunks.add(chunk);
      });
      // The stop event follows the final dataavailable event, including when
      // the browser ends capture without a call to stopRecordScreen.
      recorder.addEventListener('stop', (_) => _finishRecording());

      this.stream!.getVideoTracks()[0].addEventListener('ended', (Event event) {
        if (recorder.state != 'inactive') recorder.stop();
      });

      recorder.start();

      return true;
    } catch (e) {
      audioStream?.getTracks().forEach((track) => track.stop());
      _releaseStream();
      recordedChunks.clear();
      _recordingComplete = null;
      print("--->$e");
      return false;
    } finally {
      _isStarting = false;
    }
  }

  void _releaseStream() {
    stream?.getTracks().forEach((track) => track.stop());
    stream = null;
    mediaRecorder = null;
  }

  String _getDownloadName() {
    final currentName = name?.isNotEmpty == true ? name! : 'recording';
    final extension = mimeType?.startsWith('video/mp4') == true ? '.mp4' : '.webm';
    final lowerName = currentName.toLowerCase();

    if (lowerName.endsWith('.mp4') || lowerName.endsWith('.webm')) {
      return '${currentName.substring(0, currentName.lastIndexOf('.'))}$extension';
    }

    return '$currentName$extension';
  }

  @override
  Future<String> get stopRecordScreen {
    final complete = _recordingComplete;
    if (complete == null) {
      return Future.error(StateError('No recording has been started'));
    }
    final recorder = mediaRecorder;
    if (recorder != null && recorder.state != 'inactive') recorder.stop();
    return complete.future;
  }

  void _finishRecording() {
    final complete = _recordingComplete!;
    if (complete.isCompleted) return;
    _releaseStream();
    try {
      if (recordedChunks.isEmpty) {
        throw StateError('The browser returned no recording data');
      }
      final blob = Blob(recordedChunks, mimeType);
      final a = AnchorElement();
      final url = Url.createObjectUrl(blob);
      final downloadName = _getDownloadName();
      document.body!.append(a);
      a.style.display = "none";
      a.href = url;
      a.download = downloadName;
      try {
        a.click();
      } finally {
        a.remove();
        // Allow the browser to start consuming the download before revoking.
        Timer(const Duration(seconds: 1), () => Url.revokeObjectUrl(url));
      }
      complete.complete(downloadName);
    } catch (error, stack) {
      complete.completeError(error, stack);
    } finally {
      recordedChunks.clear();
    }
  }
}
