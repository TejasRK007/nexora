/// Helper for building FCM notification payloads.
/// Actual sending requires Cloud Functions — this prepares the data.
class NotificationHelper {
  NotificationHelper._();

  static Map<String, dynamic> matchFound({
    required String recipientUid,
    required String peerName,
    required String skill,
  }) {
    return {
      'type': 'match_found',
      'recipientUid': recipientUid,
      'title': 'New Match Found! 🎯',
      'body': '$peerName wants to exchange $skill with you',
      'data': {'screen': 'discover_peers'},
    };
  }

  static Map<String, dynamic> requestReceived({
    required String recipientUid,
    required String senderName,
    required String offeredSkill,
  }) {
    return {
      'type': 'request_received',
      'recipientUid': recipientUid,
      'title': 'Exchange Request 📩',
      'body': '$senderName wants to exchange $offeredSkill',
      'data': {'screen': 'exchange_requests'},
    };
  }

  static Map<String, dynamic> sessionReminder({
    required String recipientUid,
    required String peerName,
    required String scheduledTime,
  }) {
    return {
      'type': 'session_reminder',
      'recipientUid': recipientUid,
      'title': 'Session Starting Soon ⏰',
      'body': 'Learning session with $peerName at $scheduledTime',
      'data': {'screen': 'learning_sessions'},
    };
  }

  static Map<String, dynamic> callStarted({
    required String recipientUid,
    required String callerName,
    required String channelName,
  }) {
    return {
      'type': 'call_started',
      'recipientUid': recipientUid,
      'title': 'Incoming Call 📞',
      'body': '$callerName is calling you',
      'data': {'screen': 'video_call', 'channel': channelName},
    };
  }

  static Map<String, dynamic> newMessage({
    required String recipientUid,
    required String senderName,
    required String preview,
  }) {
    return {
      'type': 'new_message',
      'recipientUid': recipientUid,
      'title': senderName,
      'body': preview,
      'data': {'screen': 'colearn_chat'},
    };
  }
}
