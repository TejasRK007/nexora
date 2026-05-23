import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ai_chat_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/models/chat_message_model.dart';

/// AI Tutor Chat Screen — powered by OpenRouter (Gemini) with
/// markdown rendering, conversation memory, and Firestore persistence.
class TutorChatScreen extends StatefulWidget {
  const TutorChatScreen({super.key});

  @override
  State<TutorChatScreen> createState() => _TutorChatScreenState();
}

class _TutorChatScreenState extends State<TutorChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    // Initialise the chat provider with the current user's UID.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid =
          context.read<AuthProvider>().firebaseUser?.uid ?? 'anonymous';
      context.read<AiChatProvider>().initialise(uid);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────

  void _send(String text) {
    if (text.trim().isEmpty) return;
    _controller.clear();
    context.read<AiChatProvider>().sendMessage(text);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 200,
          duration: 300.ms,
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: Text('New Conversation',
            style: AppTypography.h4.copyWith(fontSize: 16)),
        content: Text('Start a fresh conversation?',
            style: AppTypography.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: AppTypography.labelLarge
                    .copyWith(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AiChatProvider>().clearChat();
              setState(() => _rating = 0);
            },
            child: Text('Clear',
                style: AppTypography.labelLarge
                    .copyWith(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildMessageList()),
            _buildRatingBar(),
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
            bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  size: 18, color: AppColors.onSurface),
            ),
          ),
          const SizedBox(width: 12),

          // AI avatar
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: AppColors.onPrimary, size: 20),
          ),
          const SizedBox(width: 10),

          // Title + status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nexora AI Tutor',
                    style: AppTypography.h4.copyWith(fontSize: 16)),
                Consumer<AiChatProvider>(
                  builder: (_, provider, __) => Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: provider.isLoading
                              ? AppColors.warning
                              : AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        provider.isLoading ? 'Thinking…' : 'Online',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // New chat button
          GestureDetector(
            onTap: _clearChat,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.add_comment_rounded,
                  size: 18, color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  // ── Message List ───────────────────────────────────────────

  Widget _buildMessageList() {
    return Consumer<AiChatProvider>(
      builder: (context, provider, _) {
        final msgs = provider.messages;

        // Show error snackbar when provider reports one
        if (provider.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(provider.errorMessage!),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              );
            }
          });
        }

        // Auto-scroll on new messages
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _scrollToBottom());

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: msgs.length + (provider.isLoading ? 1 : 0),
          itemBuilder: (context, i) {
            // Typing indicator at the end
            if (i == msgs.length && provider.isLoading) {
              return _buildTypingIndicator();
            }
            final msg = msgs[i];
            final isLast = i == msgs.length - 1;
            return _buildBubble(msg, isLast);
          },
        );
      },
    );
  }

  // ── Chat Bubble ────────────────────────────────────────────

  Widget _buildBubble(ChatMessageModel msg, bool isLast) {
    final isUser = msg.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // AI avatar
              if (!isUser) ...[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.smart_toy_rounded,
                      color: AppColors.onPrimary, size: 14),
                ),
                const SizedBox(width: 8),
              ],

              // Bubble content
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border: isUser
                        ? null
                        : Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: (isUser
                                ? AppColors.primary
                                : AppColors.onSurface)
                            .withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isUser
                      ? Text(
                          msg.content,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.onPrimary,
                            height: 1.5,
                          ),
                        )
                      : _buildMarkdownContent(msg.content),
                ),
              ),
            ],
          ),

          // Suggestions after the latest AI message
          if (!isUser && msg.suggestions != null && isLast) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: msg.suggestions!.map((s) {
                  return GestureDetector(
                    onTap: () => _send(s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        s,
                        style: AppTypography.labelSmall
                            .copyWith(color: AppColors.primary, fontSize: 11),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }

  // ── Markdown Renderer ──────────────────────────────────────

  Widget _buildMarkdownContent(String content) {
    return MarkdownBody(
      data: content,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        // Body text
        p: AppTypography.bodyMedium.copyWith(
          color: AppColors.onSurface,
          height: 1.55,
        ),
        // Headings
        h1: AppTypography.h2.copyWith(color: AppColors.onSurface),
        h2: AppTypography.h3.copyWith(color: AppColors.onSurface),
        h3: AppTypography.h4.copyWith(color: AppColors.onSurface),
        h4: AppTypography.labelLarge.copyWith(color: AppColors.onSurface),
        // Bold
        strong: AppTypography.bodyMedium.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
        // Italic
        em: AppTypography.bodyMedium.copyWith(
          fontStyle: FontStyle.italic,
          color: AppColors.onSurface,
        ),
        // Inline code
        code: AppTypography.bodySmall.copyWith(
          color: AppColors.primary,
          backgroundColor: AppColors.primaryMuted,
          fontFamily: 'monospace',
          fontSize: 12,
        ),
        // Code block
        codeblockDecoration: BoxDecoration(
          color: AppColors.primaryMuted,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        codeblockPadding: const EdgeInsets.all(12),
        // List bullets
        listBullet: AppTypography.bodyMedium.copyWith(
          color: AppColors.primary,
        ),
        // Blockquote
        blockquoteDecoration: BoxDecoration(
          border: Border(
            left: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.4), width: 3),
          ),
        ),
        blockquotePadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        // Table
        tableHead: AppTypography.labelLarge
            .copyWith(color: AppColors.onSurface),
        tableBody: AppTypography.bodySmall
            .copyWith(color: AppColors.onSurface),
        tableBorder: TableBorder.all(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(6),
        ),
        // Horizontal rule
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(
                color: AppColors.border.withValues(alpha: 0.5), width: 1),
          ),
        ),
      ),
    );
  }

  // ── Typing Indicator ───────────────────────────────────────

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: AppColors.onPrimary, size: 14),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Thinking',
                    style: AppTypography.caption
                        .copyWith(color: AppColors.onSurfaceVariant)),
                const SizedBox(width: 4),
                ...List.generate(
                  3,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text('•',
                        style: TextStyle(
                            color: AppColors.primary, fontSize: 18)),
                  )
                      .animate(onPlay: (c) => c.repeat())
                      .fadeIn(
                          duration: 400.ms,
                          delay: Duration(milliseconds: i * 200))
                      .then()
                      .fadeOut(duration: 400.ms),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  // ── Rating Bar ─────────────────────────────────────────────

  Widget _buildRatingBar() {
    return Consumer<AiChatProvider>(
      builder: (_, provider, __) {
        if (provider.messages.length <= 1) {
          return const SizedBox.shrink();
        }
        return Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: [
              Text('Rate this session',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.onSurfaceDim)),
              const SizedBox(width: 8),
              ...List.generate(
                5,
                (i) => GestureDetector(
                  onTap: () => setState(() => _rating = i + 1),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      i < _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: i < _rating
                          ? AppColors.primary
                          : AppColors.onSurfaceDim,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        );
      },
    );
  }

  // ── Input Bar ──────────────────────────────────────────────

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        border: Border(
            top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        children: [
          // Text field
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _controller,
                style: AppTypography.bodyMedium,
                maxLines: 4,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Ask anything…',
                  hintStyle: AppTypography.bodyMedium
                      .copyWith(color: AppColors.onSurfaceDim),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                ),
                onSubmitted: _send,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Send button
          Consumer<AiChatProvider>(
            builder: (_, provider, __) => GestureDetector(
              onTap: provider.isLoading
                  ? null
                  : () => _send(_controller.text),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: provider.isLoading
                      ? null
                      : AppColors.primaryGradient,
                  color: provider.isLoading
                      ? AppColors.surfaceLight
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  border: provider.isLoading
                      ? Border.all(color: AppColors.border)
                      : null,
                ),
                child: Icon(
                  provider.isLoading
                      ? Icons.hourglass_top_rounded
                      : Icons.send_rounded,
                  color: provider.isLoading
                      ? AppColors.onSurfaceDim
                      : AppColors.onPrimary,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
