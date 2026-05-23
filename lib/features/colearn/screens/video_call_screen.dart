import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../models/call_invitation_model.dart';
import '../providers/call_provider.dart';
import '../providers/call_invitation_provider.dart';
import '../services/call_invitation_service.dart';
import '../widgets/call_controls.dart';

/// Full-screen video/voice call using Agora RTC.
///
/// Authentication: App ID only (token = "").
/// Reads call params from route arguments — works for both caller and callee.
class VideoCallScreen extends StatefulWidget {
  const VideoCallScreen({super.key});

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen>
    with SingleTickerProviderStateMixin {
  String? _invitationId;
  String? _peerName;
  String? _errorMessage;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    // Pulse animation for waiting state
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _joinCall());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  /// Request permissions → parse args → join Agora channel.
  Future<void> _joinCall() async {
    // ── 1. Request runtime permissions ──
    final results = await [
      Permission.camera,
      Permission.microphone,
    ].request();

    final cameraGranted = results[Permission.camera]?.isGranted ?? false;
    final micGranted = results[Permission.microphone]?.isGranted ?? false;

    if (!cameraGranted || !micGranted) {
      if (mounted) {
        setState(() => _errorMessage = 'Camera & microphone permissions are required.');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) Navigator.pop(context);
        });
      }
      return;
    }

    // ── 2. Parse route arguments ──
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final channelName = args?['channelName'] as String? ?? 'test';
    final callType = args?['callType'] as String? ?? 'video';
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
    final participants =
        (args?['participants'] as List<dynamic>?)?.cast<String>() ?? [uid];

    _invitationId = args?['invitationId'] as String?;
    _peerName = (args?['callerName'] ?? args?['calleeName']) as String?;
    if (mounted) setState(() {});

    // ── 3. Join the Agora call (App ID only — token = "") ──
    try {
      await context.read<CallProvider>().joinCall(
            channelName: channelName,
            participants: participants.isEmpty ? [uid] : participants,
            callType: callType,
          );
    } catch (e) {
      debugPrint('[VideoCallScreen] ❌ Failed to join: $e');
      if (mounted) {
        setState(() => _errorMessage = 'Failed to connect. Please try again.');
      }
    }
  }

  Future<void> _endCall() async {
    // Mark invitation as ended
    if (_invitationId != null) {
      try {
        await CallInvitationService()
            .updateStatus(_invitationId!, CallInvitationStatus.ended);
      } catch (_) {}
      if (mounted) {
        context.read<CallInvitationProvider>().clearOutgoing();
      }
    }
    if (mounted) {
      await context.read<CallProvider>().leaveCall();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final callProvider = context.watch<CallProvider>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Error state ──
          if (_errorMessage != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.error.withValues(alpha: 0.2),
                    ),
                    child: const Icon(Icons.error_outline_rounded,
                        color: AppColors.error, size: 48),
                  ),
                  const SizedBox(height: 16),
                  Text(_errorMessage!,
                      style: AppTypography.bodyMedium
                          .copyWith(color: Colors.white),
                      textAlign: TextAlign.center),
                ],
              ),
            )

          // ── Remote video (full screen) ──
          else if (callProvider.remoteUid != null &&
              callProvider.engine != null)
            SizedBox.expand(
              child: AgoraVideoView(
                controller: VideoViewController.remote(
                  rtcEngine: callProvider.engine!,
                  canvas: VideoCanvas(uid: callProvider.remoteUid!),
                  connection:
                      callProvider.rtcConnection ?? const RtcConnection(),
                ),
              ),
            )

          // ── Waiting for peer ──
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated avatar
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (_, child) =>
                        Transform.scale(scale: _pulseAnimation.value, child: child),
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1538C2), Color(0xFF0F2A9E)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1538C2)
                                .withValues(alpha: 0.4),
                            blurRadius: 30,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: _peerName != null
                            ? Text(
                                _peerName![0].toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                callProvider.isConnecting
                                    ? Icons.call_rounded
                                    : Icons.person_rounded,
                                size: 40,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    callProvider.isConnecting
                        ? 'Connecting...'
                        : 'Waiting for peer to join...',
                    style: AppTypography.h4.copyWith(color: Colors.white),
                  ),
                  if (_peerName != null && !callProvider.isConnecting)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _peerName!,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 15),
                      ),
                    ),
                  if (callProvider.isConnecting)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(
                              Colors.white.withValues(alpha: 0.7)),
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // ── Local video (PiP floating window — top right) ──
          if (callProvider.isCameraOn &&
              callProvider.isInCall &&
              callProvider.engine != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 16,
              child: GestureDetector(
                onTap: () => callProvider.switchCamera(),
                child: Container(
                  width: 110,
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3), width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 16),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: AgoraVideoView(
                    controller: VideoViewController(
                      rtcEngine: callProvider.engine!,
                      canvas: const VideoCanvas(uid: 0),
                    ),
                  ),
                ),
              ),
            ),

          // ── Top status pill (timer + connection status) ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Live indicator dot
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: callProvider.isInCall
                          ? AppColors.success
                          : AppColors.warning,
                      boxShadow: [
                        if (callProvider.isInCall)
                          BoxShadow(
                            color: AppColors.success.withValues(alpha: 0.6),
                            blurRadius: 6,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    callProvider.isInCall
                        ? callProvider.callDurationFormatted
                        : '--:--',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom controls (mute, cam, flip, end) ──
          if (_errorMessage == null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: CallControls(
                isMuted: callProvider.isMuted,
                isCameraOn: callProvider.isCameraOn,
                onToggleMute: () => callProvider.toggleMute(),
                onToggleCamera: () => callProvider.toggleCamera(),
                onSwitchCamera: () => callProvider.switchCamera(),
                onEndCall: _endCall,
              ),
            ),
        ],
      ),
    );
  }
}
