enum AiDifficulty { easy, medium, hard }

class AppSettings {
  const AppSettings({
    this.boardScale = 56,
    this.soundEnabled = true,
    this.musicEnabled = true,
    this.musicVolume = 0.5,
    this.musicTrack = 'zen',
    this.vibrationEnabled = true,
    this.showCoordinates = false,
    this.difficulty = AiDifficulty.medium,
    this.boardHintsEnabled = true,
  });

  final double boardScale;
  final bool soundEnabled;
  final bool musicEnabled;
  final double musicVolume;
  final String musicTrack;
  final bool vibrationEnabled;
  final bool showCoordinates;
  final AiDifficulty difficulty;
  final bool boardHintsEnabled;

  AppSettings copyWith({
    double? boardScale,
    bool? soundEnabled,
    bool? musicEnabled,
    double? musicVolume,
    String? musicTrack,
    bool? vibrationEnabled,
    bool? showCoordinates,
    AiDifficulty? difficulty,
    bool? boardHintsEnabled,
  }) {
    return AppSettings(
      boardScale: boardScale ?? this.boardScale,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      musicEnabled: musicEnabled ?? this.musicEnabled,
      musicVolume: musicVolume ?? this.musicVolume,
      musicTrack: musicTrack ?? this.musicTrack,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      showCoordinates: showCoordinates ?? this.showCoordinates,
      difficulty: difficulty ?? this.difficulty,
      boardHintsEnabled: boardHintsEnabled ?? this.boardHintsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.boardScale == boardScale &&
        other.soundEnabled == soundEnabled &&
        other.musicEnabled == musicEnabled &&
        other.musicVolume == musicVolume &&
        other.musicTrack == musicTrack &&
        other.vibrationEnabled == vibrationEnabled &&
        other.showCoordinates == showCoordinates &&
        other.difficulty == difficulty &&
        other.boardHintsEnabled == boardHintsEnabled;
  }

  @override
  int get hashCode => Object.hash(
    boardScale,
    soundEnabled,
    musicEnabled,
    musicVolume,
    musicTrack,
    vibrationEnabled,
    showCoordinates,
    difficulty,
    boardHintsEnabled,
  );
}
