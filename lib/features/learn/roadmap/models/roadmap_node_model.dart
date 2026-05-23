import 'package:flutter/foundation.dart';

/// A single node on the learning roadmap (roadmap.sh–style flowchart unit).
@immutable
class RoadmapNodeModel {
  const RoadmapNodeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.prerequisiteIds,
    required this.subtopics,
    required this.resourcePlaceholders,
    required this.order,
    this.completed = false,
    this.layoutDx = 0,
  });

  final String id;
  final String title;
  final String description;
  final String difficulty;
  final int estimatedMinutes;
  final List<String> prerequisiteIds;
  final List<String> subtopics;
  final List<String> resourcePlaceholders;
  /// Vertical ordering (0 = top).
  final int order;
  final bool completed;
  /// Horizontal offset from canvas center for zig-zag layout.
  final double layoutDx;

  RoadmapNodeModel copyWith({
    String? id,
    String? title,
    String? description,
    String? difficulty,
    int? estimatedMinutes,
    List<String>? prerequisiteIds,
    List<String>? subtopics,
    List<String>? resourcePlaceholders,
    int? order,
    bool? completed,
    double? layoutDx,
  }) {
    return RoadmapNodeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      difficulty: difficulty ?? this.difficulty,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      prerequisiteIds: prerequisiteIds ?? this.prerequisiteIds,
      subtopics: subtopics ?? this.subtopics,
      resourcePlaceholders: resourcePlaceholders ?? this.resourcePlaceholders,
      order: order ?? this.order,
      completed: completed ?? this.completed,
      layoutDx: layoutDx ?? this.layoutDx,
    );
  }

  Map<String, dynamic> toFirestoreNode() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'difficulty': difficulty,
      'estimatedMinutes': estimatedMinutes,
      'prerequisiteIds': prerequisiteIds,
      'subtopics': subtopics,
      'resourcePlaceholders': resourcePlaceholders,
      'order': order,
    };
  }

  static RoadmapNodeModel fromFirestoreMap(Map<String, dynamic> m, {bool completed = false}) {
    return RoadmapNodeModel(
      id: m['id'] as String? ?? '',
      title: m['title'] as String? ?? '',
      description: m['description'] as String? ?? '',
      difficulty: m['difficulty'] as String? ?? 'Medium',
      estimatedMinutes: (m['estimatedMinutes'] as num?)?.toInt() ?? 30,
      prerequisiteIds: List<String>.from(m['prerequisiteIds'] as List? ?? const []),
      subtopics: List<String>.from(m['subtopics'] as List? ?? const []),
      resourcePlaceholders: List<String>.from(m['resourcePlaceholders'] as List? ?? const []),
      order: (m['order'] as num?)?.toInt() ?? 0,
      completed: completed,
      layoutDx: (m['layoutDx'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Directed edge for drawing connectors (typically derived from [RoadmapNodeModel.order]).
@immutable
class RoadmapEdgeModel {
  const RoadmapEdgeModel({required this.fromId, required this.toId});

  final String fromId;
  final String toId;
}
