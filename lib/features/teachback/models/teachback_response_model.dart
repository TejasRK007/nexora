/// Nexora TeachBack — Response Model
/// Captures the student's voice response: audio path, transcript, and metadata.
class TeachBackResponse {
  final String uid;
  final String? audioFilePath; // Local path to recorded audio
  final String? audioUrl;      // Remote URL after upload (future use)
  final String transcript;
  final DateTime timestamp;

  const TeachBackResponse({
    required this.uid,
    this.audioFilePath,
    this.audioUrl,
    required this.transcript,
    required this.timestamp,
  });

  factory TeachBackResponse.fromMap(Map<String, dynamic> map) {
    return TeachBackResponse(
      uid: map['uid'] as String? ?? '',
      audioFilePath: map['audioFilePath'] as String?,
      audioUrl: map['audioUrl'] as String?,
      transcript: map['transcript'] as String? ?? '',
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'audioFilePath': audioFilePath,
        'audioUrl': audioUrl,
        'transcript': transcript,
        'timestamp': timestamp.toIso8601String(),
      };

  TeachBackResponse copyWith({
    String? uid,
    String? audioFilePath,
    String? audioUrl,
    String? transcript,
    DateTime? timestamp,
  }) {
    return TeachBackResponse(
      uid: uid ?? this.uid,
      audioFilePath: audioFilePath ?? this.audioFilePath,
      audioUrl: audioUrl ?? this.audioUrl,
      transcript: transcript ?? this.transcript,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
