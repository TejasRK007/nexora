import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../navigation/app_router.dart';
import '../../../providers/auth_provider.dart';
import '../models/call_invitation_model.dart';
import '../providers/call_invitation_provider.dart';

// ══════════════════════════════════════════════════════════════
// CALLEE-SIDE: Incoming ringing overlay
// ══════════════════════════════════════════════════════════════

/// Wraps the widget tree and shows a full-screen incoming call UI
/// whenever a ringing [CallInvitationModel] is received by the current user.
class IncomingCallOverlay extends StatefulWidget {
  final Widget child;
  const IncomingCallOverlay({super.key, required this.child});

  @override
  State<IncomingCallOverlay> createState() => _IncomingCallOverlayState();
}

class _IncomingCallOverlayState extends State<IncomingCallOverlay> {
  Timer? _expiryTimer;
  String? _shownId;

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  void _startExpiry(CallInvitationModel inv) {
    _expiryTimer?.cancel();
    _expiryTimer = Timer(const Duration(seconds: 45), () {
      if (mounted) {
        context.read<CallInvitationProvider>().declineInvitation(inv);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final incoming =
        context.watch<CallInvitationProvider>().incomingRinging;

    if (incoming != null && incoming.id != _shownId) {
      _shownId = incoming.id;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _startExpiry(incoming));
    } else if (incoming == null) {
      _expiryTimer?.cancel();
      _shownId = null;
    }

    return Stack(
      children: [
        widget.child,
        if (incoming != null)
          Positioned.fill(
            child: _IncomingCallSheet(
              invitation: incoming,
              onAccept: () async {
                _expiryTimer?.cancel();
                final uid =
                    context.read<AuthProvider>().firebaseUser?.uid ?? '';
                final channel = await context
                    .read<CallInvitationProvider>()
                    .acceptInvitation(incoming);
                if (channel != null && mounted) {
                  Navigator.pushNamed(
                    context,
                    AppRouter.videoCall,
                    arguments: {
                      'channelName': channel,
                      'callType': incoming.callType,
                      'invitationId': incoming.id,
                      'participants': [incoming.callerId, incoming.calleeId],
                      'peerId': incoming.callerId,
                      'callerName': incoming.callerName,
                      'isCallee': true,
                      'currentUid': uid,
                    },
                  );
                }
              },
              onDecline: () async {
                _expiryTimer?.cancel();
                await context
                    .read<CallInvitationProvider>()
                    .declineInvitation(incoming);
              },
            ).animate().fadeIn(duration: 300.ms),
          ),
      ],
    );
  }
}

class _IncomingCallSheet extends StatefulWidget {
  final CallInvitationModel invitation;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _IncomingCallSheet({
    required this.invitation,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  State<_IncomingCallSheet> createState() => _IncomingCallSheetState();
}

class _IncomingCallSheetState extends State<_IncomingCallSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _pulseAnim;
  int _seconds = 45;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds > 0 && mounted) setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _countdown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invitation;
    final initial =
        inv.callerName.isNotEmpty ? inv.callerName[0].toUpperCase() : '?';

    return Material(
      color: Colors.black.withValues(alpha: 0.88),
      child: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            // Pulsing avatar
            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, child) =>
                  Transform.scale(scale: _pulseAnim.value, child: child),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1538C2), Color(0xFF0F2A9E)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1538C2).withValues(alpha: 0.55),
                      blurRadius: 36,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(initial,
                      style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 28),

            Text(inv.callerName,
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.5)),
            const SizedBox(height: 8),

            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  inv.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                  color: Colors.white.withValues(alpha: 0.65),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  inv.isVideo
                      ? 'Incoming Video Session'
                      : 'Incoming Voice Session',
                  style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.65),
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Skill exchange context
            if (inv.callerTeaches != null || inv.calleeTeaches != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (inv.callerTeaches != null) ...[
                      Icon(Icons.school_rounded,
                          color: Colors.white.withValues(alpha: 0.75),
                          size: 14),
                      const SizedBox(width: 6),
                      Text(inv.callerTeaches!,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ],
                    if (inv.callerTeaches != null &&
                        inv.calleeTeaches != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(Icons.swap_horiz_rounded,
                            color: Colors.white.withValues(alpha: 0.5),
                            size: 18),
                      ),
                    if (inv.calleeTeaches != null) ...[
                      Text(inv.calleeTeaches!,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(width: 6),
                      Icon(Icons.school_rounded,
                          color: Colors.white.withValues(alpha: 0.75),
                          size: 14),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 12),
            Text('Auto-declines in ${_seconds}s',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 12)),

            const Spacer(flex: 3),

            // Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RingButton(
                    label: 'Decline',
                    icon: Icons.call_end_rounded,
                    color: const Color(0xFFD32F2F),
                    onTap: widget.onDecline,
                  ),
                  const SizedBox(width: 32),
                  _RingButton(
                    label: 'Accept',
                    icon: inv.isVideo
                        ? Icons.videocam_rounded
                        : Icons.call_rounded,
                    color: const Color(0xFF2E7D32),
                    onTap: widget.onAccept,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// CALLER-SIDE: Outgoing ringing overlay
// ══════════════════════════════════════════════════════════════

/// Wraps the widget tree and shows a "Ringing…" screen while the caller
/// waits for the callee to accept. Auto-navigates to [VideoCallScreen]
/// when the callee accepts.
class OutgoingCallOverlay extends StatefulWidget {
  final Widget child;
  const OutgoingCallOverlay({super.key, required this.child});

  @override
  State<OutgoingCallOverlay> createState() => _OutgoingCallOverlayState();
}

class _OutgoingCallOverlayState extends State<OutgoingCallOverlay> {
  bool _navigated = false;

  @override
  Widget build(BuildContext context) {
    final invProvider = context.watch<CallInvitationProvider>();
    final outgoing = invProvider.outgoingInvitation;
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';

    // Auto-navigate when callee accepts
    if (outgoing != null &&
        outgoing.status == CallInvitationStatus.accepted &&
        !_navigated) {
      _navigated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushNamed(
            context,
            AppRouter.videoCall,
            arguments: {
              'channelName': outgoing.channelName,
              'callType': outgoing.callType,
              'invitationId': outgoing.id,
              'participants': [outgoing.callerId, outgoing.calleeId],
              'peerId': outgoing.calleeId,
              'calleeName': outgoing.calleeName,
              'isCallee': false,
              'currentUid': uid,
            },
          ).then((_) {
            if (mounted) {
              context.read<CallInvitationProvider>().markEnded();
              _navigated = false;
            }
          });
        }
      });
    }

    if (outgoing == null) _navigated = false;

    final isRinging = outgoing?.status == CallInvitationStatus.ringing;
    final isDeclined = outgoing?.status == CallInvitationStatus.declined;
    final isCancelled = outgoing?.status == CallInvitationStatus.cancelled;

    return Stack(
      children: [
        widget.child,
        if (isRinging && outgoing != null)
          Positioned.fill(
            child: _OutgoingSheet(
              invitation: outgoing,
              onCancel: () =>
                  context.read<CallInvitationProvider>().cancelOutgoing(),
            ).animate().fadeIn(duration: 300.ms),
          ),
        if (isDeclined || isCancelled)
          _StatusBanner(
            message: isDeclined
                ? '${outgoing!.calleeName} declined'
                : 'Call cancelled',
            icon: Icons.call_end_rounded,
            color: AppColors.error,
            onDismiss: () =>
                context.read<CallInvitationProvider>().clearOutgoing(),
          ),
      ],
    );
  }
}

class _OutgoingSheet extends StatefulWidget {
  final CallInvitationModel invitation;
  final VoidCallback onCancel;
  const _OutgoingSheet({required this.invitation, required this.onCancel});

  @override
  State<_OutgoingSheet> createState() => _OutgoingSheetState();
}

class _OutgoingSheetState extends State<_OutgoingSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _pulseAnim;
  int _dotCount = 1;
  Timer? _dotTimer;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.12)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    _dotTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _dotCount = (_dotCount % 3) + 1);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _dotTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invitation;
    final initial =
        inv.calleeName.isNotEmpty ? inv.calleeName[0].toUpperCase() : '?';

    return Material(
      color: Colors.black.withValues(alpha: 0.92),
      child: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, child) =>
                  Transform.scale(scale: _pulseAnim.value, child: child),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                      colors: [Color(0xFF1538C2), Color(0xFF0F2A9E)]),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF1538C2).withValues(alpha: 0.5),
                        blurRadius: 36,
                        spreadRadius: 10),
                  ],
                ),
                child: Center(
                  child: Text(initial,
                      style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 28),

            Text(inv.calleeName,
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 8),

            Text(
              'Ringing${'.' * _dotCount}',
              style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w500),
            ),

            const Spacer(flex: 3),

            // End call button
            GestureDetector(
              onTap: widget.onCancel,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD32F2F),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFFD32F2F).withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 4),
                  ],
                ),
                child: const Icon(Icons.call_end_rounded,
                    color: Colors.white, size: 32),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Cancel',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

// ── Shared UI helpers ──────────────────────────────────────────

class _RingButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RingButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                    color: color.withValues(alpha: 0.5),
                    blurRadius: 20,
                    spreadRadius: 4),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 10),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatefulWidget {
  final String message;
  final IconData icon;
  final Color color;
  final VoidCallback onDismiss;

  const _StatusBanner({
    required this.message,
    required this.icon,
    required this.color,
    required this.onDismiss,
  });

  @override
  State<_StatusBanner> createState() => _StatusBannerState();
}

class _StatusBannerState extends State<_StatusBanner> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: widget.color.withValues(alpha: 0.4),
                  blurRadius: 12),
            ],
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(widget.message,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
              ),
              GestureDetector(
                onTap: widget.onDismiss,
                child: const Icon(Icons.close, color: Colors.white, size: 18),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: -0.3);
  }
}
