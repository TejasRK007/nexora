import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exchange_request_model.dart';
import '../models/match_model.dart';
import '../services/colearn_firestore_service.dart';

/// Manages exchange request lifecycle (send, accept, reject).
class ExchangeProvider extends ChangeNotifier {
  final ColearnFirestoreService _service;

  List<ExchangeRequestModel> _incoming = [];
  List<ExchangeRequestModel> _outgoing = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _incomingSub;
  StreamSubscription? _outgoingSub;

  ExchangeProvider(this._service);

  List<ExchangeRequestModel> get incoming => _incoming;
  List<ExchangeRequestModel> get outgoing => _outgoing;
  bool get isLoading => _isLoading;
  int get pendingCount => _incoming.where((r) => r.status.name == 'pending').length;
  String? get error => _error;

  /// Start listening to exchange requests.
  void listenToRequests(String uid) {
    _incomingSub?.cancel();
    _outgoingSub?.cancel();
    _incomingSub = _service.streamIncomingRequests(uid).listen(
      (list) {
        _incoming = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('[ExchangeProvider] Incoming error: $e'),
    );
    _outgoingSub = _service.streamOutgoingRequests(uid).listen(
      (list) {
        _outgoing = list;
        notifyListeners();
      },
      onError: (e) => debugPrint('[ExchangeProvider] Outgoing error: $e'),
    );
  }

  /// Send a new exchange request.
  Future<bool> sendRequest(ExchangeRequestModel request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.createExchangeRequest(request);
      return true;
    } catch (e) {
      _error = 'Failed to send request: $e';
      debugPrint('[ExchangeProvider] $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Accept a request and create a match + chat session.
  /// Returns the chatId of the newly created chat session, or null on failure.
  Future<String?> acceptRequest(ExchangeRequestModel request) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      // 1. Update request status
      await _service.updateRequestStatus(request.id, ExchangeRequestStatus.accepted);

      // 2. Create a match
      final match = MatchModel(
        id: '',
        userIds: [request.senderId, request.receiverId],
        matchedSkills: {
          request.senderId: request.offeredSkill,
          request.receiverId: request.requestedSkill,
        },
        matchScore: 80,
        status: MatchStatus.active,
        createdAt: DateTime.now(),
      );
      final matchId = await _service.createMatch(match);

      // 3. Create a chat session using raw map (avoids type mismatch)
      final chatData = {
        'participants': [request.senderId, request.receiverId],
        'lastMessage': '🎉 Exchange accepted! Start chatting.',
        'lastMessageAt': Timestamp.now(),
        'unreadCount': {request.senderId: 1, request.receiverId: 0},
        'matchId': matchId,
        'exchangeInfo': {
          'senderTeaches': request.offeredSkill,
          'receiverTeaches': request.requestedSkill,
          'senderName': request.senderName,
          'receiverName': request.receiverName,
        },
      };
      final chatId = await _service.createChatSessionFromMap(chatData);

      // 4. Link chat to match
      await FirebaseFirestore.instance
          .collection('matches')
          .doc(matchId)
          .update({'chatId': chatId});

      // 5. Also store chatId on the exchange request for quick retrieval
      await FirebaseFirestore.instance
          .collection('exchange_requests')
          .doc(request.id)
          .update({'chatId': chatId});

      debugPrint('[ExchangeProvider] Accepted request ${request.id}, match=$matchId, chat=$chatId');
      return chatId;
    } catch (e) {
      _error = 'Failed to accept request: $e';
      debugPrint('[ExchangeProvider] Accept error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reject a request.
  Future<void> rejectRequest(String requestId) async {
    try {
      await _service.updateRequestStatus(requestId, ExchangeRequestStatus.rejected);
    } catch (e) {
      debugPrint('[ExchangeProvider] Reject error: $e');
    }
  }

  @override
  void dispose() {
    _incomingSub?.cancel();
    _outgoingSub?.cancel();
    super.dispose();
  }
}
