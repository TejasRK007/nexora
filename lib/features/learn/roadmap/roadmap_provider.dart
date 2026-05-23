import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models/roadmap_node_model.dart';
import 'roadmap_service.dart';
import 'roadmap_templates.dart';

/// Drives smart roadmap UI state, progress stream, and Firestore writes.
class RoadmapProvider extends ChangeNotifier {
  RoadmapProvider(this._service);

  final RoadmapService _service;

  RoadmapTopicResolution? _resolution;
  List<RoadmapNodeModel> _nodes = const [];
  List<RoadmapEdgeModel> _edges = const [];
  Set<String> _completed = {};
  String? _expandedNodeId;
  String? _uid;
  bool _loading = true;
  Object? _loadError;
  StreamSubscription<Set<String>>? _progressSub;

  RoadmapTopicResolution? get resolution => _resolution;
  List<RoadmapNodeModel> get nodes => _nodes;
  List<RoadmapEdgeModel> get edges => _edges;
  String? get expandedNodeId => _expandedNodeId;
  bool get loading => _loading;
  Object? get loadError => _loadError;

  double get masteryProgress => _nodes.isEmpty ? 0 : _nodes.where((n) => n.completed).length / _nodes.length;

  RoadmapNodeModel? get recommendedNext {
    final sorted = [..._nodes]..sort((a, b) => a.order.compareTo(b.order));
    for (final n in sorted) {
      if (!n.completed) return n;
    }
    return null;
  }

  Future<void> load({Map<String, dynamic>? args, String? uid}) async {
    _uid = uid;
    _completed = {};
    await _progressSub?.cancel();
    _progressSub = null;
    _loading = true;
    _loadError = null;
    notifyListeners();

    try {
      final r = _service.resolveFromArguments(args);
      _resolution = r;
      final loaded = await _service.loadNodes(r);
      _edges = RoadmapTemplates.edgesFromOrderedNodes(loaded);
      _applyCompletion(loaded, _completed);
      _nodes = loaded;

      if (uid != null && uid.isNotEmpty) {
        _progressSub = _service.watchCompletedNodeIds(uid, r).listen((ids) {
          _completed = ids;
          _nodes = _mergeCompletion(_nodes, ids);
          notifyListeners();
        });
      } else {
        _completed = {};
      }
    } catch (e, st) {
      _loadError = e;
      debugPrint('[RoadmapProvider] load failed: $e\n$st');
      _nodes = const [];
      _edges = const [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setExpanded(String? nodeId) {
    _expandedNodeId = nodeId;
    notifyListeners();
  }

  List<RoadmapNodeModel> _mergeCompletion(List<RoadmapNodeModel> base, Set<String> ids) {
    return base.map((n) => n.copyWith(completed: ids.contains(n.id))).toList();
  }

  void _applyCompletion(List<RoadmapNodeModel> base, Set<String> ids) {
    _nodes = _mergeCompletion(base, ids);
  }

  Future<void> toggleNodeCompleted(String nodeId) async {
    final idx = _nodes.indexWhere((n) => n.id == nodeId);
    if (idx < 0) return;
    final next = !_nodes[idx].completed;

    final uid = _uid;
    final r = _resolution;
    if (uid == null || uid.isEmpty || r == null) {
      final updatedSet = {..._completed};
      if (next) {
        updatedSet.add(nodeId);
      } else {
        updatedSet.remove(nodeId);
      }
      _completed = updatedSet;
      _nodes = _mergeCompletion(_nodes, updatedSet);
      notifyListeners();
      return;
    }

    final updatedSet = {..._completed};
    if (next) {
      updatedSet.add(nodeId);
    } else {
      updatedSet.remove(nodeId);
    }

    _completed = updatedSet;
    _nodes = _mergeCompletion(_nodes, updatedSet);
    notifyListeners();

    await _service.setNodeCompleted(
      uid: uid,
      resolution: r,
      nodeId: nodeId,
      completed: next,
      allCompletedIds: updatedSet.toList()..sort(),
    );
    await _service.mergeProgressMeta(uid, r, _nodes.length, updatedSet.length);
  }

  @override
  void dispose() {
    unawaited(_progressSub?.cancel());
    super.dispose();
  }
}
