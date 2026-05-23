import 'models/roadmap_node_model.dart';

/// Curated roadmap graphs (client-side). Future: merge with `roadmaps/` Firestore CMS.
class RoadmapTemplates {
  RoadmapTemplates._();

  static const double _zig = 72;

  static List<RoadmapNodeModel> _chain(String roadmapKey, List<Map<String, dynamic>> raw) {
    return List.generate(raw.length, (i) {
      final m = raw[i];
      final prev = i > 0 ? '${roadmapKey}_n${i - 1}' : '';
      return RoadmapNodeModel(
        id: m['id'] as String? ?? '${roadmapKey}_n$i',
        title: m['title'] as String,
        description: m['description'] as String,
        difficulty: m['difficulty'] as String? ?? 'Medium',
        estimatedMinutes: (m['minutes'] as num?)?.toInt() ?? 30,
        prerequisiteIds: prev.isEmpty ? const [] : [prev],
        subtopics: List<String>.from(m['subtopics'] as List? ?? const []),
        resourcePlaceholders: const ['Nexora Library', 'Practice set', 'Video primer'],
        order: i,
        layoutDx: i.isEven ? -_zig : _zig,
      );
    });
  }

  /// Optional override when adaptive [topicId] maps to a named curriculum.
  static const Map<String, String> adaptiveTopicIdToTemplateKey = {
    'flutter_basics': 'flutter',
    'python_core': 'python',
    'sql_data': 'data_engineering',
    'algebra': 'mathematics',
    'trigonometry': 'mathematics',
    'calculus_basics': 'mathematics',
    'probability_stats': 'mathematics',
    'operating_systems': 'dsa',
    'thermodynamics': 'science',
    'electricity_magnetism': 'science',
  };

  static List<RoadmapNodeModel>? curatedForTemplateKey(String key) {
    switch (key) {
      case 'flutter':
        return _chain('flutter', [
          {'id': 'flutter_n0', 'title': 'Dart foundations', 'description': 'Types, functions, async/await, null safety.', 'difficulty': 'Easy', 'minutes': 120, 'subtopics': const ['Syntax', 'Packages', 'Analysis']},
          {'id': 'flutter_n1', 'title': 'Widgets & layout', 'description': 'Stateless vs Stateful, BuildContext, constraints.', 'difficulty': 'Easy', 'minutes': 180, 'subtopics': const ['Row/Column', 'Flex', 'Stack']},
          {'id': 'flutter_n2', 'title': 'State management', 'description': 'setState, Provider/Riverpod, separation of concerns.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['Lift state up', 'DI']},
          {'id': 'flutter_n3', 'title': 'Navigation & routing', 'description': 'Navigator 2, deep links, transitions.', 'difficulty': 'Medium', 'minutes': 120, 'subtopics': const ['Routes', 'Guards']},
          {'id': 'flutter_n4', 'title': 'Networking & JSON', 'description': 'http/dio, models, error handling.', 'difficulty': 'Medium', 'minutes': 150, 'subtopics': const ['REST', 'Serialization']},
          {'id': 'flutter_n5', 'title': 'Persistence & platform', 'description': 'Local storage, plugins, platform channels.', 'difficulty': 'Hard', 'minutes': 180, 'subtopics': const ['SQLite', 'Secure storage']},
          {'id': 'flutter_n6', 'title': 'Testing & release', 'description': 'widget/integration tests, CI, store release.', 'difficulty': 'Hard', 'minutes': 200, 'subtopics': const ['Golden tests', 'Fastlane']},
        ]);
      case 'frontend':
        return _chain('frontend', [
          {'id': 'fe_n0', 'title': 'Internet & HTTP', 'description': 'DNS, TLS, cookies, caching basics.', 'difficulty': 'Easy', 'minutes': 60, 'subtopics': const ['How web works']},
          {'id': 'fe_n1', 'title': 'HTML', 'description': 'Semantic markup, forms, accessibility.', 'difficulty': 'Easy', 'minutes': 90, 'subtopics': const ['DOM', 'a11y']},
          {'id': 'fe_n2', 'title': 'CSS', 'description': 'Selectors, flex/grid, responsive design.', 'difficulty': 'Easy', 'minutes': 150, 'subtopics': const ['Animations', 'Variables']},
          {'id': 'fe_n3', 'title': 'JavaScript', 'description': 'ES modules, DOM APIs, async patterns.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['Closures', 'Promises']},
          {'id': 'fe_n4', 'title': 'React', 'description': 'Components, hooks, composition patterns.', 'difficulty': 'Medium', 'minutes': 300, 'subtopics': const ['useEffect', 'Context']},
          {'id': 'fe_n5', 'title': 'State management', 'description': 'Redux/Zustand, server cache libraries.', 'difficulty': 'Medium', 'minutes': 180, 'subtopics': const ['TanStack Query']},
          {'id': 'fe_n6', 'title': 'API handling', 'description': 'REST/GraphQL clients, auth headers, retries.', 'difficulty': 'Medium', 'minutes': 120, 'subtopics': const ['OpenAPI']},
          {'id': 'fe_n7', 'title': 'Deployment', 'description': 'CDN, CI/CD, edge hosting, observability.', 'difficulty': 'Hard', 'minutes': 120, 'subtopics': const ['Vercel', 'Netlify']},
        ]);
      case 'dsa':
        return _chain('dsa', [
          {'id': 'dsa_n0', 'title': 'Complexity & big-O', 'description': 'Time/space, recurrence, amortized analysis.', 'difficulty': 'Easy', 'minutes': 90, 'subtopics': const ['Asymptotics']},
          {'id': 'dsa_n1', 'title': 'Arrays & strings', 'description': 'Two pointers, sliding window, hashing.', 'difficulty': 'Easy', 'minutes': 180, 'subtopics': const ['Prefix sums']},
          {'id': 'dsa_n2', 'title': 'Linked structures', 'description': 'Lists, stacks, queues, monotonic stack.', 'difficulty': 'Easy', 'minutes': 120, 'subtopics': const ['Deque']},
          {'id': 'dsa_n3', 'title': 'Trees & heaps', 'description': 'BST, traversals, priority queues.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['Trie']},
          {'id': 'dsa_n4', 'title': 'Graphs', 'description': 'BFS/DFS, shortest paths, union-find.', 'difficulty': 'Medium', 'minutes': 300, 'subtopics': const ['Topo sort']},
          {'id': 'dsa_n5', 'title': 'DP & greedy', 'description': 'States, memoization, classical patterns.', 'difficulty': 'Hard', 'minutes': 360, 'subtopics': const ['Knapsack', 'LCS']},
          {'id': 'dsa_n6', 'title': 'System design lite', 'description': 'Trade-offs, scaling reads/writes, caches.', 'difficulty': 'Hard', 'minutes': 180, 'subtopics': const ['CAP']},
        ]);
      case 'ai_ml':
        return _chain('ai_ml', [
          {'id': 'ai_n0', 'title': 'Linear algebra & calculus', 'description': 'Vectors, matrices, gradients — ML numerics.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['Eigen', 'Derivatives']},
          {'id': 'ai_n1', 'title': 'Probability & stats', 'description': 'Distributions, MLE, information theory intro.', 'difficulty': 'Medium', 'minutes': 180, 'subtopics': const ['Bayes']},
          {'id': 'ai_n2', 'title': 'Python for ML', 'description': 'NumPy, pandas, plotting, notebooks.', 'difficulty': 'Easy', 'minutes': 120, 'subtopics': const ['Colab']},
          {'id': 'ai_n3', 'title': 'Supervised learning', 'description': 'Regression, classification, metrics, CV.', 'difficulty': 'Medium', 'minutes': 300, 'subtopics': const ['RF', 'SVM']},
          {'id': 'ai_n4', 'title': 'Neural networks', 'description': 'Backprop, activations, regularization.', 'difficulty': 'Hard', 'minutes': 360, 'subtopics': const ['CNN', 'RNN']},
          {'id': 'ai_n5', 'title': 'Deep learning frameworks', 'description': 'PyTorch/TF training loops, GPUs.', 'difficulty': 'Hard', 'minutes': 300, 'subtopics': const ['AMP']},
          {'id': 'ai_n6', 'title': 'MLOps & ethics', 'description': 'Deployment, monitoring, fairness, privacy.', 'difficulty': 'Hard', 'minutes': 180, 'subtopics': const ['Drift']},
        ]);
      case 'cybersecurity':
        return _chain('cyber', [
          {'id': 'cy_n0', 'title': 'Security mindset & threats', 'description': 'CIA triad, STRIDE, common attack classes.', 'difficulty': 'Easy', 'minutes': 60, 'subtopics': const ['Threat modeling']},
          {'id': 'cy_n1', 'title': 'Networking & protocols', 'description': 'TCP/IP, TLS, DNS, firewalls.', 'difficulty': 'Easy', 'minutes': 120, 'subtopics': const ['Wireshark']},
          {'id': 'cy_n2', 'title': 'Cryptography basics', 'description': 'Symmetric/asymmetric, hashes, PKI.', 'difficulty': 'Medium', 'minutes': 180, 'subtopics': const ['AES', 'RSA']},
          {'id': 'cy_n3', 'title': 'Web security', 'description': 'OWASP Top 10, XSS, CSRF, SSRF.', 'difficulty': 'Medium', 'minutes': 200, 'subtopics': const ['CSP']},
          {'id': 'cy_n4', 'title': 'Identity & access', 'description': 'OAuth2/OIDC, MFA, RBAC/ABAC.', 'difficulty': 'Medium', 'minutes': 150, 'subtopics': const ['JWT']},
          {'id': 'cy_n5', 'title': 'Cloud & infra hardening', 'description': 'IAM least privilege, secrets, logging.', 'difficulty': 'Hard', 'minutes': 200, 'subtopics': const ['CSPM']},
          {'id': 'cy_n6', 'title': 'Incident response', 'description': 'Detection, containment, forensics intro.', 'difficulty': 'Hard', 'minutes': 120, 'subtopics': const ['Playbooks']},
        ]);
      case 'python':
        return _chain('python', [
          {'id': 'py_n0', 'title': 'Syntax & data types', 'description': 'Variables, collections, comprehensions.', 'difficulty': 'Easy', 'minutes': 90, 'subtopics': const ['Lists', 'Dicts']},
          {'id': 'py_n1', 'title': 'Functions & modules', 'description': 'Scopes, packages, virtualenvs.', 'difficulty': 'Easy', 'minutes': 90, 'subtopics': const ['pip']},
          {'id': 'py_n2', 'title': 'OOP & patterns', 'description': 'Classes, protocols, dataclasses.', 'difficulty': 'Medium', 'minutes': 150, 'subtopics': const ['ABC']},
          {'id': 'py_n3', 'title': 'File I/O & errors', 'description': 'Context managers, exceptions, logging.', 'difficulty': 'Medium', 'minutes': 90, 'subtopics': const ['pathlib']},
          {'id': 'py_n4', 'title': 'Testing & tooling', 'description': 'pytest, typing, formatters, CI.', 'difficulty': 'Medium', 'minutes': 120, 'subtopics': const ['mypy']},
          {'id': 'py_n5', 'title': 'Async & performance', 'description': 'asyncio, profiling, C extensions intro.', 'difficulty': 'Hard', 'minutes': 180, 'subtopics': const ['uvloop']},
        ]);
      case 'data_engineering':
        return _chain('data', [
          {'id': 'de_n0', 'title': 'Relational model', 'description': 'Keys, normalization, transactions.', 'difficulty': 'Easy', 'minutes': 90, 'subtopics': const ['ERD']},
          {'id': 'de_n1', 'title': 'SQL mastery', 'description': 'JOINs, aggregates, window functions.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['CTEs']},
          {'id': 'de_n2', 'title': 'Indexing & performance', 'description': 'B-trees, explain plans, partitioning.', 'difficulty': 'Hard', 'minutes': 180, 'subtopics': const ['Vacuum']},
          {'id': 'de_n3', 'title': 'Pipelines & ETL', 'description': 'Batch vs stream, idempotency, CDC.', 'difficulty': 'Hard', 'minutes': 240, 'subtopics': const ['Airflow']},
        ]);
      case 'mathematics':
        return _chain('math', [
          {'id': 'ma_n0', 'title': 'Foundations', 'description': 'Sets, logic, proof techniques.', 'difficulty': 'Easy', 'minutes': 120, 'subtopics': const ['Induction']},
          {'id': 'ma_n1', 'title': 'Algebra & functions', 'description': 'Polynomials, inequalities, sequences.', 'difficulty': 'Easy', 'minutes': 180, 'subtopics': const ['Series']},
          {'id': 'ma_n2', 'title': 'Geometry & trig', 'description': 'Vectors, identities, coordinate geometry.', 'difficulty': 'Medium', 'minutes': 200, 'subtopics': const ['Unit circle']},
          {'id': 'ma_n3', 'title': 'Calculus', 'description': 'Limits, derivatives, integrals.', 'difficulty': 'Hard', 'minutes': 360, 'subtopics': const ['Applications']},
          {'id': 'ma_n4', 'title': 'Probability', 'description': 'Combinatorics, distributions, expectation.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['Bayes']},
        ]);
      case 'science':
        return _chain('sci', [
          {'id': 'sc_n0', 'title': 'Scientific method', 'description': 'Measurement, uncertainty, units.', 'difficulty': 'Easy', 'minutes': 60, 'subtopics': const ['SI']},
          {'id': 'sc_n1', 'title': 'Mechanics', 'description': 'Newton laws, energy, momentum.', 'difficulty': 'Medium', 'minutes': 240, 'subtopics': const ['Kinematics']},
          {'id': 'sc_n2', 'title': 'Thermodynamics', 'description': 'Laws, entropy, heat engines.', 'difficulty': 'Hard', 'minutes': 200, 'subtopics': const ['Cycles']},
          {'id': 'sc_n3', 'title': 'E&M', 'description': 'Fields, circuits, Maxwell intro.', 'difficulty': 'Hard', 'minutes': 260, 'subtopics': const ['Circuits']},
        ]);
      default:
        return null;
    }
  }

  /// Vertical curriculum from adaptive catalog concepts + synthesis milestones.
  static List<RoadmapNodeModel> generatedForTopic({
    required String roadmapKey,
    required String displayTitle,
    required List<String> concepts,
  }) {
    final nodes = <RoadmapNodeModel>[];
    var order = 0;
    String? prevId;
    if (concepts.isNotEmpty) {
      for (final c in concepts) {
        final id = '${roadmapKey}_c$order';
        nodes.add(
          RoadmapNodeModel(
            id: id,
            title: c,
            description: 'Core concept within $displayTitle — practise with Adaptive Challenge.',
            difficulty: order < 2 ? 'Easy' : 'Medium',
            estimatedMinutes: 45 + order * 15,
            prerequisiteIds: prevId == null ? const [] : [prevId],
            subtopics: const ['Drills', 'Flashcards'],
            resourcePlaceholders: const ['Nexora Library', 'Adaptive quiz'],
            order: order,
            layoutDx: order.isEven ? -_zig : _zig,
          ),
        );
        prevId = id;
        order++;
      }
    }
    const tail = [
      ('Practice block', 'Problem sets and spaced repetition.', 'Medium', 90),
      ('Application', 'Real-world mini projects and case studies.', 'Medium', 120),
      ('Assessment', 'Timed review and mastery check.', 'Hard', 60),
    ];
    for (final t in tail) {
      final id = '${roadmapKey}_t$order';
      nodes.add(
        RoadmapNodeModel(
          id: id,
          title: t.$1,
          description: t.$2,
          difficulty: t.$3,
          estimatedMinutes: t.$4,
          prerequisiteIds: prevId == null ? const <String>[] : <String>[prevId],
          subtopics: const ['Portfolio piece'],
          resourcePlaceholders: const ['AI Tutor', 'TeachBack'],
          order: order,
          layoutDx: order.isEven ? -_zig : _zig,
        ),
      );
      prevId = id;
      order++;
    }
    return nodes;
  }

  static List<RoadmapEdgeModel> edgesFromOrderedNodes(List<RoadmapNodeModel> nodes) {
    if (nodes.length < 2) return const [];
    final sorted = [...nodes]..sort((a, b) => a.order.compareTo(b.order));
    final edges = <RoadmapEdgeModel>[];
    for (var i = 0; i < sorted.length - 1; i++) {
      edges.add(RoadmapEdgeModel(fromId: sorted[i].id, toId: sorted[i + 1].id));
    }
    return edges;
  }
}
