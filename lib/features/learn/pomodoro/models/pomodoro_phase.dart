/// Current segment of the Pomodoro cycle.
enum PomodoroPhase {
  idle,
  focus,
  shortBreak,
  longBreak,
}

extension PomodoroPhaseX on PomodoroPhase {
  String get label {
    switch (this) {
      case PomodoroPhase.idle:
        return 'Ready';
      case PomodoroPhase.focus:
        return 'Focus';
      case PomodoroPhase.shortBreak:
        return 'Short break';
      case PomodoroPhase.longBreak:
        return 'Long break';
    }
  }

  bool get isActive => this != PomodoroPhase.idle;
}
