import 'dart:async';
import 'package:flutter/material.dart';
import '../models/call_invitation_model.dart';
import '../services/call_invitation_service.dart';

/// Manages the real-time call invitation lifecycle for the current user.
///
/// Acts as **both** the callee-side (listens for incoming ringing) and
/// caller-side (tracks the outgoing invitation status).
class CallInvitationProvider extends ChangeNotifier {
  final CallInvitationService _service;

  // ── Callee-side state ──────────────────────────────────
  List<CallInvitationModel> _incoming = [];
  StreamSubscription? _incomingSub;

  // ── Caller-side state ──────────────────────────────────
  CallInvitationModel? _outgoingInvitation;
  StreamSubscription? _outgoingSub;
  bool _isSending = false;
  String? _error;

  CallInvitationProvider(this._service);

  // ── Getters ───────────────────────────────────────────

  /// The latest ringing invitation directed at the current user, or null.
  CallInvitationModel? get incomingRinging =>
      _incoming.isNotEmpty ? _incoming.first : null;

  bool get hasIncomingCall => _incoming.isNotEmpty;

  CallInvitationModel? get outgoingInvitation => _outgoingInvitation;

  bool get isSending => _isSending;
  String? get error => _error;

  /// Whether the callee accepted our outgoing call.
  bool get calleeAccepted =>
      _outgoingInvitation?.status == CallInvitationStatus.accepted;

  /// Whether the callee declined our outgoing call.
  bool get calleeDeclined =>
      _outgoingInvitation?.status == CallInvitationStatus.declined;

  // ── Callee-side ───────────────────────────────────────

  /// Start listening for incoming ringing invitations for [uid].
  void listenForIncoming(String uid) {
    _incomingSub?.cancel();
    _incomingSub = _service.streamIncomingRinging(uid).listen(
      (list) {
        _incoming = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('[CallInvitationProvider] Incoming error: $e'),
    );
  }

  /// Accept an incoming call invitation.
  /// Returns the channel name so the UI can navigate to VideoCallScreen.
  Future<String?> acceptInvitation(CallInvitationModel invitation) async {
    try {
      await _service.updateStatus(
          invitation.id, CallInvitationStatus.accepted);
      return invitation.channelName;
    } catch (e) {
      debugPrint('[CallInvitationProvider] Accept error: $e');
      return null;
    }
  }

  /// Decline an incoming call invitation.
  Future<void> declineInvitation(CallInvitationModel invitation) async {
    try {
      await _service.updateStatus(
          invitation.id, CallInvitationStatus.declined);
    } catch (e) {
      debugPrint('[CallInvitationProvider] Decline error: $e');
    }
  }

  // ── Caller-side ───────────────────────────────────────

  /// Send a call invitation and watch for callee response.
  /// Returns the created [CallInvitationModel] (with its Firestore ID).
  Future<CallInvitationModel?> sendCallInvitation({
    required String callerId,
    required String callerName,
    required String calleeId,
    required String calleeName,
    required String callType,
    String? callerTeaches,
    String? calleeTeaches,
  }) async {
    _isSending = true;
    _error = null;
    notifyListeners();

    try {
      final channelName =
          CallInvitationModel.makeChannelName(callerId, calleeId);

      final invitation = CallInvitationModel(
        id: '',
        callerId: callerId,
        callerName: callerName,
        calleeId: calleeId,
        calleeName: calleeName,
        channelName: channelName,
        callType: callType,
        status: CallInvitationStatus.ringing,
        createdAt: DateTime.now(),
        callerTeaches: callerTeaches,
        calleeTeaches: calleeTeaches,
      );

      final invitationId = await _service.sendInvitation(invitation);
      final sentInvitation = invitation.copyWith(id: invitationId);

      _outgoingInvitation = sentInvitation;
      notifyListeners();

      // Watch for callee response
      _outgoingSub?.cancel();
      _outgoingSub =
          _service.streamOutgoing(invitationId).listen((updated) {
        _outgoingInvitation = updated;
        notifyListeners();
      });

      return sentInvitation;
    } catch (e) {
      _error = 'Failed to send call invitation: $e';
      debugPrint('[CallInvitationProvider] Send error: $e');
      return null;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  /// Cancel the current outgoing invitation (e.g. caller hangs up while ringing).
  Future<void> cancelOutgoing() async {
    final inv = _outgoingInvitation;
    if (inv == null) return;
    try {
      await _service.updateStatus(inv.id, CallInvitationStatus.cancelled);
    } catch (e) {
      debugPrint('[CallInvitationProvider] Cancel error: $e');
    }
    _outgoingSub?.cancel();
    _outgoingSub = null;
    _outgoingInvitation = null;
    notifyListeners();
  }

  /// Mark outgoing call as ended.
  Future<void> markEnded() async {
    final inv = _outgoingInvitation;
    if (inv != null && inv.status == CallInvitationStatus.accepted) {
      await _service.updateStatus(inv.id, CallInvitationStatus.ended);
    }
    _outgoingSub?.cancel();
    _outgoingSub = null;
    _outgoingInvitation = null;
    notifyListeners();
  }

  /// Clear outgoing state (used when leaving video call screen).
  void clearOutgoing() {
    _outgoingSub?.cancel();
    _outgoingSub = null;
    _outgoingInvitation = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _incomingSub?.cancel();
    _outgoingSub?.cancel();
    super.dispose();
  }
}
