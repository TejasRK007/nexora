import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../models/contest_model.dart';
import '../providers/live_quiz_provider.dart';
import 'package:provider/provider.dart';

/// Realtime contest chat panel for live quiz screen.
///
/// TODO: Moderator controls (mute / slow mode) should be enforced server-side.
class ContestChatPanel extends StatefulWidget {
  final String contestId;
  final List<ContestChatMessage> messages;
  final String uid;
  final String displayName;

  const ContestChatPanel({
    super.key,
    required this.contestId,
    required this.messages,
    required this.uid,
    required this.displayName,
  });

  @override
  State<ContestChatPanel> createState() => _ContestChatPanelState();
}

class _ContestChatPanelState extends State<ContestChatPanel> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  static const _quickReactions = ['🔥', '😮', '🎉', '💯', '👍', '😅'];

  @override
  void didUpdateWidget(ContestChatPanel old) {
    super.didUpdateWidget(old);
    if (widget.messages.length != old.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _send({String? emoji}) async {
    final text = emoji ?? _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    _controller.clear();

    await context.read<LiveQuizProvider>().sendChatMessage(
          contestId: widget.contestId,
          uid: widget.uid,
          displayName: widget.displayName,
          text: emoji != null ? '' : text,
          emoji: emoji,
        );

    if (mounted) setState(() => _sending = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.chat_rounded,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('Live Chat', style: AppTypography.h4),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Quick reactions
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: _quickReactions
                .map((e) => GestureDetector(
                      onTap: () => _send(emoji: e),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.scaffold,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(e,
                            style: const TextStyle(fontSize: 18)),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),

        // Message list
        Expanded(
          child: widget.messages.isEmpty
              ? Center(
                  child: Text('No messages yet. Say hi! 👋',
                      style: AppTypography.caption),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  physics: const BouncingScrollPhysics(),
                  itemCount: widget.messages.length,
                  itemBuilder: (ctx, i) {
                    final msg = widget.messages[i];
                    final isMe = msg.uid == widget.uid;
                    return _ChatBubble(message: msg, isMe: isMe)
                        .animate(
                          key: ValueKey(msg.id),
                        )
                        .fadeIn(duration: 250.ms)
                        .slideY(begin: 0.1);
                  },
                ),
        ),

        // Input
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          color: AppColors.surface,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: 120,
                  maxLines: 1,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Say something...',
                    hintStyle: AppTypography.caption,
                    filled: true,
                    fillColor: AppColors.scaffold,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  onSubmitted: (_) => _send(),
                  textInputAction: TextInputAction.send,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _sending ? null : _send,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.send_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ContestChatMessage message;
  final bool isMe;

  const _ChatBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final isEmoji = message.text.isEmpty && message.emoji != null;
    final initial = message.displayName.isNotEmpty
        ? message.displayName[0].toUpperCase()
        : '?';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.surfaceLight,
              child: Text(initial,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
            ),
            const SizedBox(width: 6),
          ],
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.55,
            ),
            padding: isEmoji
                ? const EdgeInsets.all(4)
                : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: isEmoji
                ? null
                : BoxDecoration(
                    color: isMe ? AppColors.primary : AppColors.scaffold,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(14),
                      topRight: const Radius.circular(14),
                      bottomLeft: Radius.circular(isMe ? 14 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 14),
                    ),
                  ),
            child: isEmoji
                ? Text(message.emoji!, style: const TextStyle(fontSize: 28))
                : Text(
                    message.text,
                    style: TextStyle(
                      color: isMe ? Colors.white : AppColors.onSurface,
                      fontSize: 13,
                    ),
                  ),
          ),
          if (isMe) const SizedBox(width: 4),
        ],
      ),
    );
  }
}
