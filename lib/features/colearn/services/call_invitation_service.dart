import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/call_invitation_model.dart';

/// Firestore service for real-time call invitations.
/// Collection: `call_invitations`
class CallInvitationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _invitations => _db.collection('call_invitations');

  // ── Send ──────────────────────────────────────────────

  /// Create a new call invitation. Returns the invitation document ID.
  Future<String> sendInvitation(CallInvitationModel invitation) async {
    try {
      final doc = await _invitations.add(invitation.toMap());
      debugPrint('[CallInvitationService] Sent invitation ${doc.id}');
      return doc.id;
    } catch (e) {
      debugPrint('[CallInvitationService] Error sending invitation: $e');
      rethrow;
    }
  }

  // ── Update status ─────────────────────────────────────

  Future<void> updateStatus(
      String invitationId, CallInvitationStatus status) async {
    try {
      await _invitations.doc(invitationId).update({'status': status.name});
      debugPrint('[CallInvitationService] $invitationId → ${status.name}');
    } catch (e) {
      debugPrint('[CallInvitationService] Error updating status: $e');
    }
  }

  // ── Streams ───────────────────────────────────────────

  /// Stream invitations WHERE callee = [uid] AND status = ringing.
  /// Uses single where clause to avoid composite index requirement.
  /// Status filtering is done in-memory.
  Stream<List<CallInvitationModel>> streamIncomingRinging(String uid) {
    return _invitations
        .where('calleeId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => CallInvitationModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id))
          .where((inv) => inv.status == CallInvitationStatus.ringing)
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      debugPrint('[CallInvitationService] Incoming ringing for $uid: ${list.length} found');
      return list;
    });
  }

  /// Stream outgoing invitation for caller — so caller knows if callee accepted.
  Stream<CallInvitationModel?> streamOutgoing(String invitationId) {
    return _invitations.doc(invitationId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return CallInvitationModel.fromMap(
          doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  // ── Cleanup ───────────────────────────────────────────

  /// Cancel all ringing invitations sent by [callerId] to [calleeId].
  Future<void> cancelOutgoingRinging(
      String callerId, String calleeId) async {
    try {
      final snap = await _invitations
          .where('callerId', isEqualTo: callerId)
          .get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['calleeId'] == calleeId && data['status'] == 'ringing') {
          batch.update(doc.reference, {'status': 'cancelled'});
        }
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[CallInvitationService] Error cancelling: $e');
    }
  }

  /// Expire any ringing invitations older than [maxAgeSeconds] for this callee.
  Future<void> expireMissed(String calleeId,
      {int maxAgeSeconds = 60}) async {
    try {
      final cutoff = DateTime.now().subtract(Duration(seconds: maxAgeSeconds));
      final snap = await _invitations
          .where('calleeId', isEqualTo: calleeId)
          .get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['status'] != 'ringing') continue;
        final inv = CallInvitationModel.fromMap(data, doc.id);
        if (inv.createdAt.isBefore(cutoff)) {
          batch.update(doc.reference, {'status': 'missed'});
        }
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[CallInvitationService] Error expiring: $e');
    }
  }
}
