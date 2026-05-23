import 'dart:async';
import 'dart:io';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Nexora TeachBack — Voice Recording Service
///
/// Handles microphone permissions, audio recording lifecycle,
/// and timer management using the `record` package.
///
/// TODO: In production, also upload to Firebase Storage so the
/// audio is accessible for server-side processing.
class VoiceRecordingService {
  final AudioRecorder _recorder = AudioRecorder();
  Timer? _timer;
  int _elapsedSeconds = 0;

  bool _isRecording = false;
  bool _isPaused = false;
  String? _currentPath;

  // ── Public state getters ───────────────────────────────────
  bool get isRecording => _isRecording;
  bool get isPaused => _isPaused;
  int get elapsedSeconds => _elapsedSeconds;
  String? get currentPath => _currentPath;

  /// Formats elapsed seconds as MM:SS.
  String get formattedDuration {
    final m = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── Permission handling ────────────────────────────────────

  /// Requests microphone permission and returns the resulting status.
  Future<PermissionStatus> requestMicPermission() async {
    final status = await Permission.microphone.request();
    return status;
  }

  /// Returns whether we currently have microphone permission.
  Future<bool> hasMicPermission() async {
    return Permission.microphone.isGranted;
  }

  // ── Recording lifecycle ────────────────────────────────────

  /// Starts recording audio to a temporary file.
  /// Returns the file path where recording is saved.
  ///
  /// Throws [VoiceRecordingException] if permission is denied
  /// or the recorder fails to start.
  Future<String> startRecording({void Function(int)? onTick}) async {
    // 1. Check permission
    final hasPermission = await hasMicPermission();
    if (!hasPermission) {
      final status = await requestMicPermission();
      if (!status.isGranted) {
        throw VoiceRecordingException(
          status.isPermanentlyDenied
              ? 'Microphone permission permanently denied. Please enable it in Settings.'
              : 'Microphone permission is required to use TeachBack.',
          isPermanentlyDenied: status.isPermanentlyDenied,
        );
      }
    }

    // 2. Build output path in app temp directory
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '${dir.path}/teachback_$timestamp.m4a';
    _currentPath = path;

    // 3. Start recording
    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );
    } catch (e) {
      throw VoiceRecordingException('Failed to start recording: ${e.toString()}');
    }

    // 4. Start timer
    _isRecording = true;
    _isPaused = false;
    _elapsedSeconds = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      onTick?.call(_elapsedSeconds);
    });

    return path;
  }

  /// Pauses the current recording.
  Future<void> pauseRecording() async {
    if (!_isRecording || _isPaused) return;
    await _recorder.pause();
    _timer?.cancel();
    _isPaused = true;
  }

  /// Resumes a paused recording.
  Future<void> resumeRecording({void Function(int)? onTick}) async {
    if (!_isRecording || !_isPaused) return;
    await _recorder.resume();
    _isPaused = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      onTick?.call(_elapsedSeconds);
    });
  }

  /// Stops recording and returns the path to the saved audio file.
  /// Returns null if no recording was active.
  Future<String?> stopRecording() async {
    _timer?.cancel();
    _timer = null;
    if (!_isRecording) return null;

    try {
      final path = await _recorder.stop();
      _isRecording = false;
      _isPaused = false;
      return path ?? _currentPath;
    } catch (e) {
      _isRecording = false;
      throw VoiceRecordingException('Failed to stop recording: ${e.toString()}');
    }
  }

  /// Cancels and discards the current recording.
  Future<void> cancelRecording() async {
    _timer?.cancel();
    _timer = null;
    try {
      await _recorder.cancel();
    } catch (_) {}
    // Delete the temp file if it exists
    if (_currentPath != null) {
      final file = File(_currentPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    _isRecording = false;
    _isPaused = false;
    _currentPath = null;
    _elapsedSeconds = 0;
  }

  /// Checks whether the recorder is currently active.
  Future<bool> isCurrentlyRecording() async {
    return _recorder.isRecording();
  }

  /// Release all resources.
  Future<void> dispose() async {
    _timer?.cancel();
    await _recorder.dispose();
  }
}

/// Custom exception for voice recording errors.
class VoiceRecordingException implements Exception {
  final String message;
  final bool isPermanentlyDenied;

  const VoiceRecordingException(
    this.message, {
    this.isPermanentlyDenied = false,
  });

  @override
  String toString() => 'VoiceRecordingException: $message';
}
