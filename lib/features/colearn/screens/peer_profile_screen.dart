import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/nexora_card.dart';
import '../../../providers/auth_provider.dart';
import '../models/skill_profile_model.dart';
import '../models/exchange_request_model.dart';
import '../models/skill_catalog.dart';
import '../providers/exchange_provider.dart';
import '../providers/skill_provider.dart';
import '../services/colearn_firestore_service.dart';
import '../widgets/proficiency_badge.dart';
import '../widgets/online_indicator.dart';

/// Full peer profile view with send request action.
class PeerProfileScreen extends StatefulWidget {
  const PeerProfileScreen({super.key});

  @override
  State<PeerProfileScreen> createState() => _PeerProfileScreenState();
}

class _PeerProfileScreenState extends State<PeerProfileScreen> {
  SkillProfileModel? _peer;
  bool _isLoading = true;
  String? _selectedOffer;
  String? _selectedRequest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPeer());
  }

  Future<void> _loadPeer() async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final peerId = args?['peerId'] as String?;
    if (peerId == null) return;

    final service = ColearnFirestoreService();
    final profile = await service.getSkillProfile(peerId);
    if (mounted) setState(() { _peer = profile; _isLoading = false; });
  }

  Future<void> _sendRequest() async {
    if (_selectedOffer == null || _selectedRequest == null || _peer == null) return;
    final user = context.read<AuthProvider>().currentUserData;
    if (user == null) return;

    final request = ExchangeRequestModel(
      id: '',
      senderId: user.uid,
      receiverId: _peer!.uid,
      senderName: user.name,
      receiverName: _peer!.displayName,
      offeredSkill: _selectedOffer!,
      requestedSkill: _selectedRequest!,
      createdAt: DateTime.now(),
    );
    await context.read<ExchangeProvider>().sendRequest(request);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exchange request sent! 🎉'), backgroundColor: AppColors.success),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        title: Text(_peer?.displayName ?? 'Peer Profile', style: AppTypography.h3),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _peer == null
              ? const Center(child: Text('Profile not found'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileHeader(),
                      const SizedBox(height: 20),
                      _buildStatsRow(),
                      const SizedBox(height: 20),
                      _buildSkillsSection('Skills They Teach', _peer!.knownSkills, AppColors.success),
                      const SizedBox(height: 16),
                      _buildSkillsSection('Skills They Want', _peer!.learningSkills, AppColors.warning),
                      const SizedBox(height: 16),
                      _buildAvailability(),
                      if (_peer!.bio.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildBio(),
                      ],
                      const SizedBox(height: 24),
                      _buildExchangeForm(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
    );
  }

  Widget _buildProfileHeader() {
    final initial = _peer!.displayName.isNotEmpty ? _peer!.displayName[0].toUpperCase() : '?';
    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Text(initial, style: TextStyle(color: AppColors.primary, fontSize: 28, fontWeight: FontWeight.bold)),
            ),
            Positioned(bottom: 2, right: 2, child: OnlineIndicator(isOnline: _peer!.isOnline, size: 14)),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_peer!.displayName, style: AppTypography.h2),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (_peer!.rating > 0) ...[
                    const Icon(Icons.star_rounded, size: 16, color: Color(0xFFFFB300)),
                    const SizedBox(width: 2),
                    Text(_peer!.ratingDisplay, style: AppTypography.labelMedium),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    _peer!.isOnline ? 'Online' : 'Offline',
                    style: AppTypography.caption.copyWith(
                      color: _peer!.isOnline ? AppColors.success : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _statTile('🔥', '${_peer!.streak}', 'Streak'),
        _statTile('⚡', '${_peer!.xp}', 'XP'),
        _statTile('🤝', '${_peer!.completedExchanges}', 'Exchanges'),
        _statTile('📖', '${_peer!.learningHours}h', 'Learning'),
      ],
    ).animate().fadeIn(delay: 100.ms, duration: 400.ms);
  }

  Widget _statTile(String emoji, String value, String label) {
    return Expanded(
      child: NexoraCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(value, style: AppTypography.labelLarge),
            Text(label, style: AppTypography.labelSmall),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillsSection(String title, List<SkillEntry> skills, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.h4.copyWith(color: color)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: skills.map((s) {
            final cat = SkillCatalog.byName(s.skillName);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (cat?.color ?? color).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: (cat?.color ?? color).withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cat != null) Icon(cat.icon, size: 14, color: cat.color),
                  if (cat != null) const SizedBox(width: 6),
                  Text(s.skillName, style: AppTypography.labelMedium),
                  const SizedBox(width: 6),
                  ProficiencyBadge(level: s.proficiency, compact: true),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 300.ms);
  }

  Widget _buildAvailability() {
    final days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Availability', style: AppTypography.h4),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(7, (i) {
            final active = _peer!.availability[days[i]] ?? false;
            return Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? AppColors.primary : AppColors.surface,
                border: Border.all(color: active ? AppColors.primary : AppColors.border),
              ),
              child: Center(
                child: Text(labels[i], style: TextStyle(
                  color: active ? Colors.white : AppColors.onSurfaceVariant,
                  fontSize: 12, fontWeight: FontWeight.w600,
                )),
              ),
            );
          }),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms, duration: 300.ms);
  }

  Widget _buildBio() {
    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About', style: AppTypography.labelLarge),
          const SizedBox(height: 6),
          Text(_peer!.bio, style: AppTypography.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildExchangeForm() {
    final myProfile = context.read<SkillProvider>().profile;
    if (myProfile == null) return const SizedBox.shrink();

    // Skills I can offer that they want
    final canOffer = myProfile.knownSkillNames
        .where((s) => _peer!.learningSkillNames.contains(s))
        .toList();
    // Skills they can teach that I want
    final canLearn = _peer!.knownSkillNames
        .where((s) => myProfile.learningSkillNames.contains(s))
        .toList();

    if (canOffer.isEmpty || canLearn.isEmpty) {
      return NexoraCard(
        child: Center(
          child: Column(
            children: [
              Icon(Icons.info_outline, color: AppColors.onSurfaceDim, size: 32),
              const SizedBox(height: 8),
              Text('No compatible skills for exchange', style: AppTypography.bodyMedium),
            ],
          ),
        ),
      );
    }

    return NexoraCard(
      gradient: LinearGradient(
        colors: [AppColors.primary.withValues(alpha: 0.05), AppColors.surface],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Send Exchange Request', style: AppTypography.h4),
          const SizedBox(height: 12),
          Text('You offer:', style: AppTypography.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: canOffer.map((s) => ChoiceChip(
              label: Text(s),
              selected: _selectedOffer == s,
              onSelected: (_) => setState(() => _selectedOffer = s),
              selectedColor: AppColors.primary.withValues(alpha: 0.2),
            )).toList(),
          ),
          const SizedBox(height: 12),
          Text('You learn:', style: AppTypography.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: canLearn.map((s) => ChoiceChip(
              label: Text(s),
              selected: _selectedRequest == s,
              onSelected: (_) => setState(() => _selectedRequest = s),
              selectedColor: AppColors.warning.withValues(alpha: 0.2),
            )).toList(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectedOffer != null && _selectedRequest != null ? _sendRequest : null,
              icon: const Icon(Icons.swap_horiz, size: 20),
              label: const Text('Send Request'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                disabledBackgroundColor: AppColors.border,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms, duration: 400.ms);
  }
}
