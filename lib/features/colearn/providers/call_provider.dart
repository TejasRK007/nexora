import 'dart:async';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import '../services/agora_service.dart';
import '../services/colearn_firestore_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Manages Agora call state for voice/video sessions.
class CallProvider extends ChangeNotifier {
  final AgoraService _agoraService;
  final ColearnFirestoreService _firestoreService;

  bool _isInCall = false;
  bool _isMuted = false;
  bool _isCameraOn = true;
  int? _remoteUid;
  String? _activeChannel;
  String? _callSessionId;
  int _callDurationSeconds = 0;
  Timer? _callTimer;
  bool _isConnecting = false;
  RtcEngineEventHandler? _eventHandler;
  RtcConnection? _rtcConnection;

  CallProvider(this._agoraService, this._firestoreService);

  bool get isInCall => _isInCall;
  bool get isMuted => _isMuted;
  bool get isCameraOn => _isCameraOn;
  int? get remoteUid => _remoteUid;
  String? get activeChannel => _activeChannel;
  int get callDurationSeconds => _callDurationSeconds;
  bool get isConnecting => _isConnecting;
  RtcEngine? get engine => _agoraService.engine;
  RtcConnection? get rtcConnection => _rtcConnection;

  String get callDurationFormatted {
    final m = (_callDurationSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_callDurationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Join a video/voice call.
  Future<void> joinCall({
    required String channelName,
    required List<String> participants,
    required String callType,
  }) async {
    _isConnecting = true;
    notifyListeners();

    try {
      await _agoraService.initialize();

      // Register event handler
      _eventHandler = RtcEngineEventHandler(
        onUserJoined: (connection, remoteUid, elapsed) {
          debugPrint('[CallProvider] Remote user joined: $remoteUid');
          _remoteUid = remoteUid;
          notifyListeners();
        },
        onUserOffline: (connection, remoteUid, reason) {
          debugPrint('[CallProvider] Remote user left: $remoteUid');
          _remoteUid = null;
          notifyListeners();
        },
        onJoinChannelSuccess: (connection, elapsed) {
          debugPrint('[CallProvider] ✅ Joined channel in ${elapsed}ms');
          _isInCall = true;
          _isConnecting = false;
          _activeChannel = channelName;
          _rtcConnection = connection;
          _startTimer();
          notifyListeners();
        },
        onConnectionLost: (connection) {
          debugPrint('[CallProvider] ⚠️ Connection lost');
        },
        onConnectionStateChanged: (connection, state, reason) {
          debugPrint('[CallProvider] Connection state: $state reason: $reason');
        },
        onError: (err, msg) {
          debugPrint('[CallProvider] ❌ Agora error: $err — $msg');
        },
      );
      _agoraService.registerEventHandler(_eventHandler!);

      // Create call session in Firestore
      _callSessionId = await _firestoreService.createCallSession({
        'participants': participants,
        'channelName': channelName,
        'callType': callType,
        'startedAt': Timestamp.now(),
      });

      // If voice-only, disable camera
      if (callType == 'voice') {
        _isCameraOn = false;
        await _agoraService.enableCamera(false);
      }

      await _agoraService.joinCall(channelName: channelName);
    } catch (e) {
      _isConnecting = false;
      notifyListeners();
      rethrow;
    }
  }

  /// Leave the current call.
  Future<void> leaveCall() async {
    _callTimer?.cancel();

    if (_eventHandler != null) {
      _agoraService.unregisterEventHandler(_eventHandler!);
      _eventHandler = null;
    }

    await _agoraService.leaveCall();

    // Save call duration
    if (_callSessionId != null) {
      await _firestoreService.endCallSession(
          _callSessionId!, _callDurationSeconds);
    }

    _isInCall = false;
    _isMuted = false;
    _isCameraOn = true;
    _remoteUid = null;
    _activeChannel = null;
    _callSessionId = null;
    _callDurationSeconds = 0;
    _isConnecting = false;
    _rtcConnection = null;
    notifyListeners();
  }

  /// Toggle microphone mute.
  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    if (_isMuted) {
      await _agoraService.muteMic();
    } else {
      await _agoraService.unmuteMic();
    }
    notifyListeners();
  }

  /// Toggle camera on/off.
  Future<void> toggleCamera() async {
    _isCameraOn = !_isCameraOn;
    await _agoraService.enableCamera(_isCameraOn);
    notifyListeners();
  }

  /// Switch between front/back camera.
  Future<void> switchCamera() async {
    await _agoraService.switchCamera();
  }

  void _startTimer() {
    _callDurationSeconds = 0;
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _callDurationSeconds++;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _agoraService.dispose();
    super.dispose();
  }
}
