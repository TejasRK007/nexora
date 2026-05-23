import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../navigation/app_router.dart';
import '../../../providers/auth_provider.dart';
import '../models/exchange_request_model.dart';
import '../providers/exchange_provider.dart';
import '../providers/call_invitation_provider.dart';
import '../widgets/exchange_request_card.dart';

/// Screen showing incoming and outgoing exchange requests with tabs.
/// Incoming tab: pending (accept/reject) + accepted (active exchanges with live session buttons).
/// Outgoing tab: all sent requests with their current status.
class ExchangeRequestsScreen extends StatelessWidget {
  const ExchangeRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          backgroundColor: AppColors.scaffold,
          elevation: 0,
          title: Text('Exchange Requests', style: AppTypography.h3),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.onSurfaceVariant,
            labelStyle: AppTypography.labelLarge,
            tabs: const [
              Tab(text: 'Incoming'),
              Tab(text: 'Outgoing'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _IncomingTab(),
            _OutgoingTab(),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Helper: send a call invitation then show a snackbar
// ──────────────────────────────────────────────────────────────
Future<void> _sendCallInvitation({
  required BuildContext context,
  required String calleeId,
  required String calleeName,
  required String callType,
  required String? callerTeaches,
  required String? calleeTeaches,
}) async {
  final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
  final callerName =
      context.read<AuthProvider>().currentUserData?.name ?? 'You';

  // Show outgoing ringing overlay — send invitation to Firestore
  final inv = await context.read<CallInvitationProvider>().sendCallInvitation(
        callerId: uid,
        callerName: callerName,
        calleeId: calleeId,
        calleeName: calleeName,
        callType: callType,
        callerTeaches: callerTeaches,
        calleeTeaches: calleeTeaches,
      );

  if (inv == null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Failed to send call invitation. Please try again.'),
        backgroundColor: AppColors.error,
      ),
    );
  }
  // The OutgoingCallOverlay (in HomeShell) will handle navigation when accepted
}

// ──────────────────────────────────────────────────────────────
class _IncomingTab extends StatelessWidget {
  const _IncomingTab();

  @override
  Widget build(BuildContext context) {
    final exchangeProvider = context.watch<ExchangeProvider>();

    final pending = exchangeProvider.incoming
        .where((r) => r.status == ExchangeRequestStatus.pending)
        .toList();
    final accepted = exchangeProvider.incoming
        .where((r) => r.status == ExchangeRequestStatus.accepted)
        .toList();

    final allItems = [...pending, ...accepted];

    if (allItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_rounded, size: 56, color: AppColors.onSurfaceDim),
            const SizedBox(height: 12),
            Text('No incoming requests', style: AppTypography.bodyMedium),
            Text(
              'When peers want to exchange, they\'ll appear here',
              style: AppTypography.caption,
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        if (pending.isNotEmpty) ...[
          _sectionLabel('⏳ Pending', AppColors.warning),
          const SizedBox(height: 8),
          ...pending.map((req) => ExchangeRequestCard(
                request: req,
                isIncoming: true,
                onAccept: () =>
                    context.read<ExchangeProvider>().acceptRequest(req),
                onReject: () =>
                    context.read<ExchangeProvider>().rejectRequest(req.id),
                onNavigateToChat: (chatId, peerId) => Navigator.pushNamed(
                  context,
                  AppRouter.colearnChat,
                  arguments: {'chatId': chatId, 'peerId': peerId},
                ),
                onStartVideoSession: ({
                  required calleeId,
                  required calleeName,
                  required callType,
                  callerTeaches,
                  calleeTeaches,
                }) =>
                    _sendCallInvitation(
                  context: context,
                  calleeId: calleeId,
                  calleeName: calleeName,
                  callType: callType,
                  callerTeaches: callerTeaches,
                  calleeTeaches: calleeTeaches,
                ),
              )),
        ],
        if (accepted.isNotEmpty) ...[
          if (pending.isNotEmpty) const SizedBox(height: 16),
          _sectionLabel('✅ Active Exchanges', AppColors.success),
          const SizedBox(height: 8),
          ...accepted.map((req) => ExchangeRequestCard(
                request: req,
                isIncoming: true,
                onNavigateToChat: (chatId, peerId) => Navigator.pushNamed(
                  context,
                  AppRouter.colearnChat,
                  arguments: {'chatId': chatId, 'peerId': peerId},
                ),
                onStartVideoSession: ({
                  required calleeId,
                  required calleeName,
                  required callType,
                  callerTeaches,
                  calleeTeaches,
                }) =>
                    _sendCallInvitation(
                  context: context,
                  calleeId: calleeId,
                  calleeName: calleeName,
                  callType: callType,
                  callerTeaches: callerTeaches,
                  calleeTeaches: calleeTeaches,
                ),
              )),
        ],
      ],
    );
  }

  Widget _sectionLabel(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
class _OutgoingTab extends StatelessWidget {
  const _OutgoingTab();

  @override
  Widget build(BuildContext context) {
    final outgoing = context.watch<ExchangeProvider>().outgoing;

    if (outgoing.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.send_rounded, size: 56, color: AppColors.onSurfaceDim),
            const SizedBox(height: 12),
            Text('No outgoing requests', style: AppTypography.bodyMedium),
            Text(
              'Discover peers and send exchange requests',
              style: AppTypography.caption,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      itemCount: outgoing.length,
      itemBuilder: (ctx, i) => ExchangeRequestCard(
        request: outgoing[i],
        isIncoming: false,
        onNavigateToChat: (chatId, peerId) => Navigator.pushNamed(
          context,
          AppRouter.colearnChat,
          arguments: {'chatId': chatId, 'peerId': peerId},
        ),
        onStartVideoSession: ({
          required calleeId,
          required calleeName,
          required callType,
          callerTeaches,
          calleeTeaches,
        }) =>
            _sendCallInvitation(
          context: context,
          calleeId: calleeId,
          calleeName: calleeName,
          callType: callType,
          callerTeaches: callerTeaches,
          calleeTeaches: calleeTeaches,
        ),
      ),
    );
  }
}
