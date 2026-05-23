import 'dart:async';

import 'package:flutter/widgets.dart';

import 'models/pomodoro_phase.dart';
import 'pomodoro_service.dart';

/// Classic Pomodoro: 25 focus → 5 short break × 3, then 20 long break after 4th focus.
class PomodoroProvider extends ChangeNotifier {
  PomodoroProvider(this._service);

  final PomodoroService _service;

  static const int focusSeconds = 25 * 60;
  static const int shortBreakSeconds = 5 * 60;
  static const int longBreakSeconds = 20 * 60;

  String? _uid;
  Timer? _timer;
  PomodoroPhase _phase = PomodoroPhase.idle;
  bool _paused = true;
  int _remaining = focusSeconds;
  int _plannedDuration = focusSeconds;
  DateTime? _phaseEndsAt;
  /// Completed focus sessions toward the next long break (1–4 while in long break).
  int _completedTowardLong = 0;
  int _cycleIndex = 0;
  int _lastNotifiedSecond = -1;
  bool _transitioning = false;

  PomodoroPhase get phase => _phase;
  bool get isPaused => _paused;
  int get remainingSeconds => _remaining;
  int get plannedDurationSeconds => _plannedDuration;
  double get progress =>
      _plannedDuration <= 0 ? 0 : 1 - (_remaining.clamp(0, _plannedDuration) / _plannedDuration);
  int get completedTowardLong => _completedTowardLong;
  int get cycleIndex => _cycleIndex;
  DateTime? get phaseEndsAt => _phaseEndsAt;

  /// Current focus number in the 4-block (1–4) while focusing.
  int get focusRoundDisplay {
    if (_phase == PomodoroPhase.focus) {
      return (_completedTowardLong + 1).clamp(1, 4);
    }
    if (_phase == PomodoroPhase.longBreak) {
      return 4;
    }
    return _completedTowardLong.clamp(1, 4);
  }

  void setUid(String? uid) => _uid = uid;

  void notifyAppLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncFromWallClock();
    }
  }

  void _syncFromWallClock() {
    if (_paused || _phase == PomodoroPhase.idle || _phaseEndsAt == null) return;
    final now = DateTime.now();
    if (!now.isBefore(_phaseEndsAt!)) {
      _handlePhaseEnded();
    } else {
      _remaining = _phaseEndsAt!.difference(now).inSeconds.clamp(0, _plannedDuration);
      notifyListeners();
    }
  }

  void startFocus() {
    _startPhase(PomodoroPhase.focus, focusSeconds);
  }

  void _startPhase(PomodoroPhase p, int seconds) {
    _cancelTimer();
    _phase = p;
    _plannedDuration = seconds;
    _remaining = seconds;
    _paused = false;
    _phaseEndsAt = DateTime.now().add(Duration(seconds: seconds));
    _lastNotifiedSecond = -1;
    _scheduleEndNotification();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void pause() {
    if (_phase == PomodoroPhase.idle || _paused) return;
    _paused = true;
    _cancelTimer();
    if (_phaseEndsAt != null) {
      _remaining = _phaseEndsAt!.difference(DateTime.now()).inSeconds.clamp(0, _plannedDuration);
    }
    _phaseEndsAt = null;
    unawaited(_service.cancelScheduledPhaseEnd());
    notifyListeners();
  }

  void resume() {
    if (_phase == PomodoroPhase.idle || !_paused) return;
    _paused = false;
    _phaseEndsAt = DateTime.now().add(Duration(seconds: _remaining));
    _scheduleEndNotification();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void reset() {
    _cancelTimer();
    unawaited(_service.cancelScheduledPhaseEnd());
    _phase = PomodoroPhase.idle;
    _paused = true;
    _remaining = focusSeconds;
    _plannedDuration = focusSeconds;
    _phaseEndsAt = null;
    _completedTowardLong = 0;
    _cycleIndex = 0;
    _lastNotifiedSecond = -1;
    _transitioning = false;
    notifyListeners();
  }

  void _tick() {
    if (_paused || _phase == PomodoroPhase.idle) return;
    final ends = _phaseEndsAt;
    if (ends == null) return;
    final now = DateTime.now();
    if (!now.isBefore(ends)) {
      _handlePhaseEnded();
      return;
    }
    final sec = ends.difference(now).inSeconds.clamp(0, _plannedDuration);
    if (sec != _remaining) {
      _remaining = sec;
      if (sec != _lastNotifiedSecond) {
        _lastNotifiedSecond = sec;
        notifyListeners();
      }
    }
  }

  void _handlePhaseEnded() {
    if (_transitioning || _phase == PomodoroPhase.idle) return;
    _transitioning = true;
    try {
      _cancelTimer();
      unawaited(_service.cancelScheduledPhaseEnd());

      final done = _phase;
      final planned = _plannedDuration;
      final uid = _uid;

      if (done == PomodoroPhase.focus) {
        _cycleIndex++;
        if (uid != null) {
          unawaited(
            _service.logFocusSession(
              uid: uid,
              completedPhase: PomodoroPhase.focus,
              plannedDurationSec: planned,
              actualElapsedSec: planned,
              cycleIndex: _cycleIndex,
            ),
          );
          unawaited(_service.mergeStatsAfterFocusSession(uid: uid, focusDurationSec: planned));
        }
        _completedTowardLong = (_completedTowardLong + 1).clamp(0, 4);
        if (_completedTowardLong >= 4) {
          unawaited(_service.showTransientNotification('Long break', 'Fourth focus done — enjoy 20 minutes off.'));
          _startPhase(PomodoroPhase.longBreak, longBreakSeconds);
        } else {
          unawaited(_service.showTransientNotification('Short break', 'Focus complete — 5 minute breather.'));
          _startPhase(PomodoroPhase.shortBreak, shortBreakSeconds);
        }
        return;
      }

      if (done == PomodoroPhase.shortBreak || done == PomodoroPhase.longBreak) {
        if (uid != null) {
          unawaited(
            _service.logFocusSession(
              uid: uid,
              completedPhase: done,
              plannedDurationSec: planned,
              actualElapsedSec: planned,
              cycleIndex: _cycleIndex,
            ),
          );
        }
        if (done == PomodoroPhase.longBreak) {
          _completedTowardLong = 0;
        }
        unawaited(_service.showTransientNotification('Focus time', 'Starting your next 25-minute block.'));
        _startPhase(PomodoroPhase.focus, focusSeconds);
      }
    } finally {
      _transitioning = false;
    }
  }

  void _scheduleEndNotification() {
    final ends = _phaseEndsAt;
    if (ends == null || _phase == PomodoroPhase.idle) return;
    late final String title;
    late final String body;
    switch (_phase) {
      case PomodoroPhase.focus:
        title = 'Focus session complete';
        body = 'Take a short break.';
        break;
      case PomodoroPhase.shortBreak:
        title = 'Break over';
        body = 'Ready for the next focus block.';
        break;
      case PomodoroPhase.longBreak:
        title = 'Long break complete';
        body = 'Start your next Pomodoro.';
        break;
      case PomodoroPhase.idle:
        return;
    }
    unawaited(_service.schedulePhaseEndNotification(endsAt: ends, title: title, body: body));
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }
}
