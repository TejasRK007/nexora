import 'package:flutter/material.dart';

/// A skill in the predefined catalog
class CatalogSkill {
  final String name;
  final IconData icon;
  final String category;
  final Color color;

  const CatalogSkill({
    required this.name,
    required this.icon,
    required this.category,
    required this.color,
  });
}

/// Predefined skill catalog for the Colearn system.
/// Skills are grouped by category for discovery and matching.
class SkillCatalog {
  SkillCatalog._();

  static const List<String> categories = [
    'Programming',
    'Design',
    'Data & AI',
    'Science',
    'Languages',
    'Business',
    'Creative',
    'Other',
  ];

  static final List<CatalogSkill> skills = [
    // Programming
    const CatalogSkill(name: 'Flutter', icon: Icons.phone_android, category: 'Programming', color: Color(0xFF0175C2)),
    const CatalogSkill(name: 'Python', icon: Icons.code, category: 'Programming', color: Color(0xFF3776AB)),
    const CatalogSkill(name: 'JavaScript', icon: Icons.javascript, category: 'Programming', color: Color(0xFFF7DF1E)),
    const CatalogSkill(name: 'Java', icon: Icons.coffee, category: 'Programming', color: Color(0xFFED8B00)),
    const CatalogSkill(name: 'C++', icon: Icons.memory, category: 'Programming', color: Color(0xFF00599C)),
    const CatalogSkill(name: 'React', icon: Icons.web, category: 'Programming', color: Color(0xFF61DAFB)),
    const CatalogSkill(name: 'Node.js', icon: Icons.dns, category: 'Programming', color: Color(0xFF339933)),
    const CatalogSkill(name: 'Swift', icon: Icons.apple, category: 'Programming', color: Color(0xFFFA7343)),
    const CatalogSkill(name: 'Kotlin', icon: Icons.android, category: 'Programming', color: Color(0xFF7F52FF)),
    // Design
    const CatalogSkill(name: 'UI/UX Design', icon: Icons.design_services, category: 'Design', color: Color(0xFFFF6B6B)),
    const CatalogSkill(name: 'Figma', icon: Icons.draw, category: 'Design', color: Color(0xFFA259FF)),
    const CatalogSkill(name: 'Graphic Design', icon: Icons.palette, category: 'Design', color: Color(0xFF00C4CC)),
    const CatalogSkill(name: 'Motion Design', icon: Icons.animation, category: 'Design', color: Color(0xFFFF9A00)),
    // Data & AI
    const CatalogSkill(name: 'Machine Learning', icon: Icons.psychology, category: 'Data & AI', color: Color(0xFF4CAF50)),
    const CatalogSkill(name: 'Data Science', icon: Icons.analytics, category: 'Data & AI', color: Color(0xFF2196F3)),
    const CatalogSkill(name: 'Deep Learning', icon: Icons.hub, category: 'Data & AI', color: Color(0xFF9C27B0)),
    const CatalogSkill(name: 'SQL', icon: Icons.storage, category: 'Data & AI', color: Color(0xFFFF5722)),
    // Science
    const CatalogSkill(name: 'Mathematics', icon: Icons.functions, category: 'Science', color: Color(0xFF3F51B5)),
    const CatalogSkill(name: 'Physics', icon: Icons.science, category: 'Science', color: Color(0xFF009688)),
    const CatalogSkill(name: 'Chemistry', icon: Icons.biotech, category: 'Science', color: Color(0xFFE91E63)),
    const CatalogSkill(name: 'Biology', icon: Icons.eco, category: 'Science', color: Color(0xFF4CAF50)),
    // Languages
    const CatalogSkill(name: 'English', icon: Icons.translate, category: 'Languages', color: Color(0xFF1A237E)),
    const CatalogSkill(name: 'Spanish', icon: Icons.language, category: 'Languages', color: Color(0xFFC62828)),
    const CatalogSkill(name: 'Japanese', icon: Icons.translate, category: 'Languages', color: Color(0xFFD32F2F)),
    // Business
    const CatalogSkill(name: 'Marketing', icon: Icons.campaign, category: 'Business', color: Color(0xFFFF6F00)),
    const CatalogSkill(name: 'Finance', icon: Icons.account_balance, category: 'Business', color: Color(0xFF1B5E20)),
    const CatalogSkill(name: 'Product Management', icon: Icons.inventory, category: 'Business', color: Color(0xFF6A1B9A)),
    // Creative
    const CatalogSkill(name: 'Photography', icon: Icons.camera_alt, category: 'Creative', color: Color(0xFF455A64)),
    const CatalogSkill(name: 'Video Editing', icon: Icons.movie, category: 'Creative', color: Color(0xFFAD1457)),
    const CatalogSkill(name: 'Music Production', icon: Icons.music_note, category: 'Creative', color: Color(0xFF6200EA)),
    // Other
    const CatalogSkill(name: 'Public Speaking', icon: Icons.mic, category: 'Other', color: Color(0xFFBF360C)),
    const CatalogSkill(name: 'Writing', icon: Icons.edit_note, category: 'Other', color: Color(0xFF33691E)),
  ];

  /// Get skills by category
  static List<CatalogSkill> byCategory(String category) =>
      skills.where((s) => s.category == category).toList();

  /// Get a skill by name
  static CatalogSkill? byName(String name) {
    try {
      return skills.firstWhere((s) => s.name == name);
    } catch (_) {
      return null;
    }
  }

  /// Get all skill names
  static List<String> get allNames => skills.map((s) => s.name).toList();

  /// Search skills by query
  static List<CatalogSkill> search(String query) {
    final q = query.toLowerCase();
    return skills.where((s) =>
        s.name.toLowerCase().contains(q) ||
        s.category.toLowerCase().contains(q)).toList();
  }
}
