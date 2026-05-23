import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/api_config.dart';

/// Agora RTC service for voice/video calls.
///
/// Authentication: App ID only (no token required).
/// The App ID is loaded from [ApiConfig] → [DevKeys].
///
/// For production, implement a token server via Firebase Cloud Functions
/// and pass per-channel tokens to [joinCall].
class AgoraService {
  RtcEngine? _engine;
  bool _isInitialized = false;

  RtcEngine? get engine => _engine;
  bool get isInitialized => _isInitialized;

  /// Initialize the Agora engine. Call once before joining any channel.
  Future<void> initialize() async {
    if (_isInitialized && _engine != null) return;

    final appId = ApiConfig.agoraAppId;
    if (appId.isEmpty) {
      throw Exception(
        '[AgoraService] App ID is not configured. '
        'Set it in lib/core/config/dev_keys.dart',
      );
    }

    try {
      _engine = createAgoraRtcEngine();
      await _engine!.initialize(RtcEngineContext(
        appId: appId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));

      // Enable video & audio
      await _engine!.enableVideo();
      await _engine!.enableAudio();
      await _engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);

      // Optimize for low-latency communication
      await _engine!.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 360),
          frameRate: 15,
          bitrate: 0, // auto
        ),
      );

      _isInitialized = true;
      debugPrint('[AgoraService] ✅ Engine initialized (App ID: ${appId.substring(0, 8)}...)');
    } catch (e) {
      debugPrint('[AgoraService] ❌ Init failed: $e');
      _engine = null;
      _isInitialized = false;
      rethrow;
    }
  }

  /// Join a channel. Token is empty for App ID–only auth.
  Future<void> joinCall({
    required String channelName,
    String? token,
    int uid = 0,
  }) async {
    if (!_isInitialized || _engine == null) await initialize();

    try {
      await _engine!.startPreview();
      await _engine!.joinChannel(
        token: token ?? '',  // Empty = App ID–only auth
        channelId: channelName,
        uid: uid,
        options: const ChannelMediaOptions(
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
        ),
      );
      debugPrint('[AgoraService] ✅ Joined channel: $channelName');
    } catch (e) {
      debugPrint('[AgoraService] ❌ Failed to join: $e');
      rethrow;
    }
  }

  /// Leave the current call channel.
  Future<void> leaveCall() async {
    try {
      await _engine?.stopPreview();
      await _engine?.leaveChannel();
      debugPrint('[AgoraService] Left channel');
    } catch (e) {
      debugPrint('[AgoraService] Error leaving: $e');
    }
  }

  /// Mute local microphone.
  Future<void> muteMic() async {
    await _engine?.muteLocalAudioStream(true);
  }

  /// Unmute local microphone.
  Future<void> unmuteMic() async {
    await _engine?.muteLocalAudioStream(false);
  }

  /// Toggle camera on/off.
  Future<void> enableCamera(bool enabled) async {
    await _engine?.enableLocalVideo(enabled);
  }

  /// Switch between front and back camera.
  Future<void> switchCamera() async {
    await _engine?.switchCamera();
  }

  /// Register event handler for remote user events.
  void registerEventHandler(RtcEngineEventHandler handler) {
    _engine?.registerEventHandler(handler);
  }

  /// Unregister event handler.
  void unregisterEventHandler(RtcEngineEventHandler handler) {
    _engine?.unregisterEventHandler(handler);
  }

  /// Clean up and release resources.
  Future<void> dispose() async {
    try {
      await _engine?.stopPreview();
      await _engine?.leaveChannel();
      await _engine?.release();
    } catch (e) {
      debugPrint('[AgoraService] Dispose error: $e');
    }
    _engine = null;
    _isInitialized = false;
    debugPrint('[AgoraService] Engine disposed');
  }
}
