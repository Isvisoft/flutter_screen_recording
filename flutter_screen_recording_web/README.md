# flutter_screen_recording

The web implementation of [`flutter_screen_recording`][1].

## Usage

This package is [endorsed](https://flutter.dev/docs/development/packages-and-plugins/developing-packages#endorsed-federated-plugin),
which means you can simply use `flutter_screen_recording` normally. This package will be automatically included in your app when you do.

## Recording formats and desktop editing

The plugin requests MP4 with explicit H.264/AVC video and, when microphone audio
is present, AAC-LC audio. It does not rely on generic `video/mp4` support, since
the browser's default codecs may be incompatible with desktop editors.

If the browser cannot record that combination, it downloads WebM with a `.webm`
extension instead. Convert WebM to H.264/AAC MP4 before importing into iMovie;
changing the filename extension alone does not convert the recording. Existing
recordings are not repaired by updating the plugin.

Recording stops and downloads automatically when screen sharing ends. All
nonempty data fragments, including the final fragment, are saved in order.
MP4 encoding and container details depend on the browser, so test an exported
sample in the intended editor. Browser playback alone does not verify iMovie
import compatibility.

[1]: ../flutter_screen_recording
