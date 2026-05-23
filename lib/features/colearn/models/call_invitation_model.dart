import 'package:cloud_firestore/cloud_firestore.dart';

/// Status lifecycle of a real-time call invitation.
enum CallInvitationStatus {
  ringing,   // Caller sent invite — callee sees overlay
  accepted,  // Callee accepted — both join channel
  declined,  // Callee declined
  cancelled, // Caller cancelled before answer
  missed,    // Callee did not respond in time
  ended;     // Call finished

  static CallInvitationStatus fromString(String v) =>
      CallInvitationStatus.values.firstWhere(
        (e) => e.name == v,
        orElse: () => CallInvitationStatus.ringing,
      );
}

/// Represents a real-time call invitation between two peers.
/// Stored in `call_invitations/{invitationId}`.
class CallInvitationModel {
  final String id;
  final String callerId;
  final String callerName;
  final String calleeId;
  final String calleeName;
  /// Deterministic Agora channel name — sorted user IDs joined with '_'
  final String channelName;
  final String callType; // 'video' | 'voice'
  final CallInvitationStatus status;
  final DateTime createdAt;
  /// Skill context shown in the overlay
  final String? callerTeaches;
  final String? calleeTeaches;

  const CallInvitationModel({
    required this.id,
    required this.callerId,
    required this.callerName,
    required this.calleeId,
    required this.calleeName,
    required this.channelName,
    this.callType = 'video',
    this.status = CallInvitationStatus.ringing,
    required this.createdAt,
    this.callerTeaches,
    this.calleeTeaches,
  });

  Map<String, dynamic> toMap() => {
        'callerId': callerId,
        'callerName': callerName,
        'calleeId': calleeId,
        'calleeName': calleeName,
        'channelName': channelName,
        'callType': callType,
        'status': status.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'callerTeaches': callerTeaches,
        'calleeTeaches': calleeTeaches,
      };

  factory CallInvitationModel.fromMap(
      Map<String, dynamic> map, String documentId) {
    return CallInvitationModel(
      id: documentId,
      callerId: map['callerId'] ?? '',
      callerName: map['callerName'] ?? '',
      calleeId: map['calleeId'] ?? '',
      calleeName: map['calleeName'] ?? '',
      channelName: map['channelName'] ?? '',
      callType: map['callType'] ?? 'video',
      status: CallInvitationStatus.fromString(map['status'] ?? 'ringing'),
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      callerTeaches: map['callerTeaches'],
      calleeTeaches: map['calleeTeaches'],
    );
  }

  CallInvitationModel copyWith({
    String? id,
    String? callerId,
    String? callerName,
    String? calleeId,
    String? calleeName,
    String? channelName,
    String? callType,
    CallInvitationStatus? status,
    DateTime? createdAt,
    String? callerTeaches,
    String? calleeTeaches,
  }) {
    return CallInvitationModel(
      id: id ?? this.id,
      callerId: callerId ?? this.callerId,
      callerName: callerName ?? this.callerName,
      calleeId: calleeId ?? this.calleeId,
      calleeName: calleeName ?? this.calleeName,
      channelName: channelName ?? this.channelName,
      callType: callType ?? this.callType,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      callerTeaches: callerTeaches ?? this.callerTeaches,
      calleeTeaches: calleeTeaches ?? this.calleeTeaches,
    );
  }

  bool get isVideo => callType == 'video';

  /// Generate a stable deterministic channel name from two user IDs.
  static String makeChannelName(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }
}
