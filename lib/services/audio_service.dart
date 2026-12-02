import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../app/constants/app_constants.dart';

/// Independent Audio Service managing alarm sound playback and previewing
/// via Native Android AudioManager/MediaPlayer to prevent overlapping audio.
class AudioService extends GetxService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.alarmChannelName);

  final RxBool isPlayingPreview = false.obs;

  Future<AudioService> init() async => this;

  /// Plays a preview of [toneKey] in Settings, stopping any prior playback first.
  Future<void> playPreview(String toneKey) async {
    try {
      await _channel.invokeMethod('playPreviewTone', {'tone': toneKey});
      isPlayingPreview.value = true;
    } on PlatformException catch (e) {
      debugPrint('AudioService playPreview error: ${e.message}');
    } on MissingPluginException {
      // Ignored in tests
    }
  }

  /// Stops any preview tone currently playing.
  Future<void> stopPreview() async {
    try {
      await _channel.invokeMethod('stopPreviewTone');
      isPlayingPreview.value = false;
    } on PlatformException catch (e) {
      debugPrint('AudioService stopPreview error: ${e.message}');
    } on MissingPluginException {
      isPlayingPreview.value = false;
    }
  }

  /// Stops all active alarm sounds immediately.
  Future<void> stopAllAudio() async {
    await stopPreview();
    try {
      await _channel.invokeMethod('stopAllAudio');
    } on PlatformException catch (e) {
      debugPrint('AudioService stopAllAudio error: ${e.message}');
    } on MissingPluginException {
      // Ignored in tests
    }
  }
}
