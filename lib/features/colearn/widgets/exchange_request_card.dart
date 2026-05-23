import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/exchange_request_model.dart';

/// Card showing an exchange request with accept/reject actions.
/// [onAccept] is async and returns the chatId so the caller can navigate.
/// [onStartVideoSession] is called when the user taps "Start Video Session" on an accepted request.
///   Passes (calleeId, calleeName, callType, callerTeaches, calleeTeaches).
class ExchangeRequestCard extends StatefulWidget {
  final ExchangeRequestModel request;
  final bool isIncoming;
  final Future<String?> Function()? onAccept;
  final VoidCallback? onReject;
  final void Function(String chatId, String peerId)? onNavigateToChat;
  /// Callback for starting a real-time video session.
  /// Parameters: (calleeId, calleeName, callType, callerTeaches, calleeTeaches)
  final void Function({
    required String calleeId,
    required String calleeName,
    required String callType,
    String? callerTeaches,
    String? calleeTeaches,
  })? onStartVideoSession;

  const ExchangeRequestCard({
    super.key,
    required this.request,
    required this.isIncoming,
    this.onAccept,
    this.onReject,
    this.onNavigateToChat,
    this.onStartVideoSession,
  });

  @override
  State<ExchangeRequestCard> createState() => _ExchangeRequestCardState();
}

class _ExchangeRequestCardState extends State<ExchangeRequestCard> {
  bool _accepting = false;

  Color get _statusColor {
    switch (widget.request.status) {
      case ExchangeRequestStatus.pending:
        return AppColors.warning;
      case ExchangeRequestStatus.accepted:
        return AppColors.success;
      case ExchangeRequestStatus.rejected:
        return AppColors.error;
      case ExchangeRequestStatus.completed:
        return AppColors.primary;
    }
  }

  Future<void> _handleAccept() async {
    if (widget.onAccept == null) return;
    setState(() => _accepting = true);
    final chatId = await widget.onAccept!();
    if (!mounted) return;
    setState(() => _accepting = false);
    if (chatId != null && widget.onNavigateToChat != null) {
      final peerId = widget.request.senderId; // receiver = current user
      widget.onNavigateToChat!(chatId, peerId);
    }
  }

  void _handleVideoCall(String callType) {
    if (widget.onStartVideoSession == null) return;
    final req = widget.request;

    // Determine who is the callee and skill context based on perspective
    if (widget.isIncoming) {
      // Current user is receiver — calling back the sender
      widget.onStartVideoSession!(
        calleeId: req.senderId,
        calleeName: req.senderName,
        callType: callType,
        callerTeaches: req.requestedSkill, // receiver teaches this
        calleeTeaches: req.offeredSkill,    // sender teaches this
      );
    } else {
      // Current user is sender — calling the receiver
      widget.onStartVideoSession!(
        calleeId: req.receiverId,
        calleeName: req.receiverName,
        callType: callType,
        callerTeaches: req.offeredSkill,   // sender teaches this
        calleeTeaches: req.requestedSkill, // receiver teaches this
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final peerName = widget.isIncoming ? req.senderName : req.receiverName;
    final initial = peerName.isNotEmpty ? peerName[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: req.status == ExchangeRequestStatus.accepted
              ? AppColors.success.withValues(alpha: 0.4)
              : AppColors.border,
          width: req.status == ExchangeRequestStatus.accepted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(peerName, style: AppTypography.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      widget.isIncoming
                          ? 'Wants to exchange with you'
                          : 'You sent a request',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  req.status.label,
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Skill Exchange Visual ────────────────────────────
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.scaffold,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        widget.isIncoming ? 'They offer' : 'You offer',
                        style: AppTypography.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          req.offeredSkill,
                          style: AppTypography.labelMedium
                              .copyWith(color: AppColors.primary),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: req.status == ExchangeRequestStatus.accepted
                        ? AppColors.success
                        : AppColors.onSurfaceVariant,
                    size: 26,
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        widget.isIncoming ? 'They want' : 'You learn',
                        style: AppTypography.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          req.requestedSkill,
                          style: AppTypography.labelMedium
                              .copyWith(color: AppColors.warning),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (req.message != null && req.message!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"${req.message}"',
              style: AppTypography.bodySmall
                  .copyWith(fontStyle: FontStyle.italic),
            ),
          ],

          // ── PENDING incoming: Accept / Decline ──────────────
          if (widget.isIncoming &&
              req.status == ExchangeRequestStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _accepting ? null : widget.onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Text('Decline',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _accepting ? null : _handleAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: _accepting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Accept',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],

          // ── ACCEPTED: Chat + Start Live Session ─────────────
          if (req.status == ExchangeRequestStatus.accepted) ...[
            const SizedBox(height: 12),

            // Active badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Exchange active — you are connected!',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Chat button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    (widget.onNavigateToChat != null && req.chatId != null)
                        ? () {
                            final peerId = widget.isIncoming
                                ? req.senderId
                                : req.receiverId;
                            widget.onNavigateToChat!(req.chatId!, peerId);
                          }
                        : null,
                icon: const Icon(Icons.chat_rounded, size: 16),
                label: const Text('Open Chat',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Live session buttons row
            Row(
              children: [
                Expanded(
                  child: _LiveSessionButton(
                    label: 'Voice Session',
                    icon: Icons.call_rounded,
                    color: const Color(0xFF2E7D32),
                    onTap: widget.onStartVideoSession != null
                        ? () => _handleVideoCall('voice')
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LiveSessionButton(
                    label: 'Video Session',
                    icon: Icons.videocam_rounded,
                    color: AppColors.primary,
                    onTap: widget.onStartVideoSession != null
                        ? () => _handleVideoCall('video')
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05);
  }
}

class _LiveSessionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _LiveSessionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.8)],
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 15),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
