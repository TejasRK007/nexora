import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

import '../../../navigation/app_router.dart';
import '../providers/skill_provider.dart';
import '../providers/matching_provider.dart';
import '../widgets/peer_match_card.dart';

/// Discovery screen showing recommended peer matches.
class DiscoverPeersScreen extends StatefulWidget {
  const DiscoverPeersScreen({super.key});

  @override
  State<DiscoverPeersScreen> createState() => _DiscoverPeersScreenState();
}

class _DiscoverPeersScreenState extends State<DiscoverPeersScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMatches());
  }

  void _loadMatches() {
    final profile = context.read<SkillProvider>().profile;
    if (profile != null) {
      context.read<MatchingProvider>().computeMatches(profile);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matchingProvider = context.watch<MatchingProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        title: Text('Discover Peers', style: AppTypography.h3),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => matchingProvider.setSearchQuery(v),
              decoration: InputDecoration(
                hintText: 'Search by name or skill...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ).animate().fadeIn(duration: 300.ms),

          // Filter chips — skills user wants to learn
          _buildFilterChips(),

          // Results
          Expanded(
            child: matchingProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : matchingProvider.suggestions.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                        physics: const BouncingScrollPhysics(),
                        itemCount: matchingProvider.suggestions.length,
                        itemBuilder: (ctx, i) {
                          final s = matchingProvider.suggestions[i];
                          return PeerMatchCard(
                            suggestion: s,
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRouter.peerProfile,
                              arguments: {'peerId': s.peerId},
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final profile = context.read<SkillProvider>().profile;
    if (profile == null) return const SizedBox.shrink();

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _filterChip('All', null),
          ...profile.learningSkillNames.map((s) => _filterChip(s, s)),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String? skill) {
    final matchingProvider = context.watch<MatchingProvider>();
    final isActive = (skill == null && matchingProvider.searchQuery.isEmpty) ||
        matchingProvider.searchQuery == skill;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => matchingProvider.setFilterSkill(skill),
        child: Chip(
          label: Text(label, style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppColors.onPrimary : AppColors.onSurfaceVariant,
          )),
          backgroundColor: isActive ? AppColors.primary : AppColors.surface,
          side: BorderSide(color: isActive ? AppColors.primary : AppColors.border),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline_rounded, size: 64, color: AppColors.onSurfaceDim),
          const SizedBox(height: 16),
          Text('No matches found', style: AppTypography.h4),
          const SizedBox(height: 8),
          Text('Try adjusting your skills or check back later', style: AppTypography.caption),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadMatches,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
