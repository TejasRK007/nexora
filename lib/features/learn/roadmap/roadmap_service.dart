import 'package:cloud_firestore/cloud_firestore.dart';

import '../adaptive/models/adaptive_topic_catalog.dart';
import 'models/roadmap_node_model.dart';
import 'roadmap_templates.dart';

/// Resolved topic: [progressKey] scopes Firestore progress; [templateKey] picks the graph template.
class RoadmapTopicResolution {
  const RoadmapTopicResolution({
    required this.progressKey,
    required this.templateKey,
    required this.displayTitle,
    this.adaptiveTopicId,
    this.seedConcepts = const [],
  });

  /// Unique key for `roadmap_progress` / `completed_nodes` (e.g. adaptive topic id).
  final String progressKey;
  /// Which curated template to render (`flutter`, `dsa`, …).
  final String templateKey;
  final String displayTitle;
  final String? adaptiveTopicId;
  final List<String> seedConcepts;
}

/// UI → Provider → Service → Firestore (`roadmaps`, `roadmap_progress`, `completed_nodes`).
class RoadmapService {
  RoadmapService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static String sanitizeKey(String raw) {
    final s = raw.toLowerCase().trim().replaceAll(RegExp(r'\s+'), '_');
    return s.replaceAll(RegExp(r'[^a-z0-9_\-]'), '').replaceAll(RegExp(r'_+'), '_');
  }

  /// Infer roadmap template from navigation arguments used across Nexora.
  RoadmapTopicResolution resolveFromArguments(Map<String, dynamic>? args) {
    final m = args ?? {};
    final topicId = (m['topicId'] as String?)?.trim();
    final topicTitle = (m['topicTitle'] as String?)?.trim();
    final chapterTitle = (m['chapterTitle'] as String?)?.trim();
    final subject = (m['subject'] as String?)?.trim();
    final subjectName = (m['subjectName'] as String?)?.trim();
    final subjectId = (m['subjectId'] as String?)?.trim();

    AdaptiveTopicEntry? catalog;
    if (topicId != null && topicId.isNotEmpty) {
      catalog = AdaptiveTopicCatalog.byId(topicId);
    }

    final titleCandidates = [
      topicTitle,
      chapterTitle,
      catalog?.topicName,
      subjectName,
      subject,
      subjectId,
    ].whereType<String>().where((e) => e.isNotEmpty).toList();

    final displayTitle = titleCandidates.isNotEmpty ? titleCandidates.first : 'Learning roadmap';

    final progressKey = topicId != null && topicId.isNotEmpty ? sanitizeKey(topicId) : sanitizeKey(displayTitle);

    final blob = titleCandidates.join(' ').toLowerCase();

    var templateKey = RoadmapTemplates.adaptiveTopicIdToTemplateKey[topicId ?? ''] ?? '';
    if (templateKey.isEmpty) {
      templateKey = _keywordTemplateKey(blob);
    }
    if (templateKey.isEmpty) {
      templateKey = progressKey;
    }

    final concepts = catalog?.concepts ?? const <String>[];

    return RoadmapTopicResolution(
      progressKey: progressKey,
      templateKey: templateKey,
      displayTitle: catalog?.topicName ?? displayTitle,
      adaptiveTopicId: topicId,
      seedConcepts: concepts,
    );
  }

  static String _keywordTemplateKey(String blob) {
    if (blob.contains('flutter')) return 'flutter';
    if (blob.contains('frontend') || blob.contains('react') || blob.contains('javascript') || blob.contains('html')) {
      return 'frontend';
    }
    if (blob.contains('dsa') || blob.contains('data structure') || blob.contains('algorithm')) return 'dsa';
    if (blob.contains('machine learning') || blob.contains('deep learning') || blob.contains('neural')) return 'ai_ml';
    if (blob.contains('cyber') || blob.contains('security')) return 'cybersecurity';
    if (blob.contains('python')) return 'python';
    if (blob.contains('sql') || blob.contains('database')) return 'data_engineering';
    if (blob.contains('math') || blob.contains('algebra') || blob.contains('calculus') || blob.contains('trig')) {
      return 'mathematics';
    }
    if (blob.contains('science') || blob.contains('physics') || blob.contains('thermo') || blob.contains('electric')) {
      return 'science';
    }
    return '';
  }

  /// Build ordered nodes (client template ± optional Firestore `roadmaps/{templateKey}` merge later).
  Future<List<RoadmapNodeModel>> loadNodes(RoadmapTopicResolution r) async {
    List<RoadmapNodeModel>? nodes = RoadmapTemplates.curatedForTemplateKey(r.templateKey);
    nodes ??= RoadmapTemplates.generatedForTopic(
      roadmapKey: r.progressKey,
      displayTitle: r.displayTitle,
      concepts: r.seedConcepts,
    );

    try {
      final snap = await _db.collection('roadmaps').doc(r.templateKey).get();
      final list = snap.data()?['nodes'] as List?;
      if (list != null && list.isNotEmpty) {
        final remote = list.map((e) => RoadmapNodeModel.fromFirestoreMap(Map<String, dynamic>.from(e as Map))).toList();
        remote.sort((a, b) => a.order.compareTo(b.order));
        return remote;
      }
    } catch (_) {}

    return nodes;
  }

  String _progressDocId(String uid, String progressKey) => '${uid}__${progressKey.replaceAll('/', '_')}';

  Stream<Set<String>> watchCompletedNodeIds(String uid, RoadmapTopicResolution r) {
    return _db.collection('roadmap_progress').doc(_progressDocId(uid, r.progressKey)).snapshots().map((snap) {
      final list = snap.data()?['completedNodeIds'] as List?;
      if (list == null) return <String>{};
      return list.map((e) => e.toString()).toSet();
    });
  }

  Future<void> mergeProgressMeta(String uid, RoadmapTopicResolution r, int totalNodes, int completedCount) async {
    final ref = _db.collection('roadmap_progress').doc(_progressDocId(uid, r.progressKey));
    final mastery = totalNodes <= 0 ? 0.0 : completedCount / totalNodes;
    await ref.set(
      {
        'uid': uid,
        'progressKey': r.progressKey,
        'templateKey': r.templateKey,
        'displayTitle': r.displayTitle,
        'masteryProgress': mastery,
        'totalNodes': totalNodes,
        'completedCount': completedCount,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> setNodeCompleted({
    required String uid,
    required RoadmapTopicResolution resolution,
    required String nodeId,
    required bool completed,
    required List<String> allCompletedIds,
  }) async {
    final docId = _progressDocId(uid, resolution.progressKey);
    final ref = _db.collection('roadmap_progress').doc(docId);

    await _db.runTransaction((tx) async {
      tx.set(
        ref,
        {
          'uid': uid,
          'progressKey': resolution.progressKey,
          'templateKey': resolution.templateKey,
          'displayTitle': resolution.displayTitle,
          'completedNodeIds': allCompletedIds,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });

    if (completed) {
      await _db.collection('completed_nodes').add({
        'uid': uid,
        'progressKey': resolution.progressKey,
        'templateKey': resolution.templateKey,
        'nodeId': nodeId,
        'completedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
