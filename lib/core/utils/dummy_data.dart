import '../../shared/models/subject_model.dart';
import '../../shared/models/question_model.dart';
import '../../shared/models/content_model.dart';

/// Education level enum — selected after sign-up
enum EducationLevel { pu, engineering, medical }

/// Nexora — Dummy Data
/// All mock data for development before Firebase integration

class DummyData {
  DummyData._();

  // ── Selected Education Level ──
  static EducationLevel _level = EducationLevel.pu;
  static EducationLevel get currentLevel => _level;
  static void setEducationLevel(EducationLevel level) => _level = level;

  /// Selected subjects for the current level
  static Set<String> _selectedSubjectIds = {};
  static Set<String> get selectedSubjectIds => _selectedSubjectIds;
  static void setSelectedSubjects(Set<String> ids) => _selectedSubjectIds = ids;

  /// Returns subjects for the current education level
  static List<SubjectModel> get subjects {
    switch (_level) {
      case EducationLevel.pu:
        return _puSubjects;
      case EducationLevel.engineering:
        return _engineeringSubjects;
      case EducationLevel.medical:
        return _medicalSubjects;
    }
  }

  // ── Medical Subjects (MBBS / BDS / Allied Health) ──
  static const List<SubjectModel> _medicalSubjects = [
    SubjectModel(id: 'anatomy', name: 'Anatomy', icon: 'science', masteryScore: 0.65, totalLessons: 55, completedLessons: 36, studyMinutes: 780, color: '#C8FF00'),
    SubjectModel(id: 'physiology', name: 'Physiology', icon: 'science', masteryScore: 0.58, totalLessons: 50, completedLessons: 29, studyMinutes: 620, color: '#00E676'),
    SubjectModel(id: 'biochemistry', name: 'Biochemistry', icon: 'science', masteryScore: 0.52, totalLessons: 45, completedLessons: 23, studyMinutes: 480, color: '#448AFF'),
    SubjectModel(id: 'pathology', name: 'Pathology', icon: 'science', masteryScore: 0.45, totalLessons: 48, completedLessons: 22, studyMinutes: 440, color: '#FFB800'),
    SubjectModel(id: 'pharmacology', name: 'Pharmacology', icon: 'science', masteryScore: 0.40, totalLessons: 52, completedLessons: 21, studyMinutes: 410, color: '#FF4D4D'),
    SubjectModel(id: 'microbiology', name: 'Microbiology', icon: 'science', masteryScore: 0.55, totalLessons: 40, completedLessons: 22, studyMinutes: 380, color: '#E040FB'),
    SubjectModel(id: 'forensic_med', name: 'Forensic Medicine', icon: 'science', masteryScore: 0.38, totalLessons: 30, completedLessons: 11, studyMinutes: 200, color: '#26C6DA'),
    SubjectModel(id: 'community_med', name: 'Community Medicine', icon: 'science', masteryScore: 0.50, totalLessons: 35, completedLessons: 18, studyMinutes: 300, color: '#FFA726'),
    SubjectModel(id: 'surgery', name: 'General Surgery', icon: 'science', masteryScore: 0.35, totalLessons: 60, completedLessons: 21, studyMinutes: 450, color: '#EF5350'),
    SubjectModel(id: 'medicine', name: 'General Medicine', icon: 'science', masteryScore: 0.42, totalLessons: 65, completedLessons: 27, studyMinutes: 520, color: '#66BB6A'),
  ];

  // ── PU Subjects (Grades 11–12, Science/Commerce Stream) ──
  static const List<SubjectModel> _puSubjects = [
    SubjectModel(id: 'physics', name: 'Physics', icon: 'science', masteryScore: 0.62, totalLessons: 55, completedLessons: 34, studyMinutes: 720, color: '#C8FF00'),
    SubjectModel(id: 'chemistry', name: 'Chemistry', icon: 'science', masteryScore: 0.55, totalLessons: 52, completedLessons: 28, studyMinutes: 610, color: '#00E676'),
    SubjectModel(id: 'math_pu', name: 'Mathematics', icon: 'calculate', masteryScore: 0.70, totalLessons: 60, completedLessons: 42, studyMinutes: 840, color: '#448AFF'),
    SubjectModel(id: 'biology', name: 'Biology', icon: 'menu_book', masteryScore: 0.48, totalLessons: 48, completedLessons: 23, studyMinutes: 440, color: '#FFB800'),
    SubjectModel(id: 'cs_pu', name: 'Computer Science', icon: 'computer', masteryScore: 0.75, totalLessons: 40, completedLessons: 30, studyMinutes: 520, color: '#FF4D4D'),
    SubjectModel(id: 'english_pu', name: 'English Literature', icon: 'menu_book', masteryScore: 0.80, totalLessons: 28, completedLessons: 22, studyMinutes: 310, color: '#E040FB'),
    SubjectModel(id: 'accountancy', name: 'Accountancy', icon: 'calculate', masteryScore: 0.44, totalLessons: 35, completedLessons: 15, studyMinutes: 280, color: '#26C6DA'),
    SubjectModel(id: 'economics', name: 'Economics', icon: 'history_edu', masteryScore: 0.50, totalLessons: 30, completedLessons: 15, studyMinutes: 250, color: '#FFA726'),
    SubjectModel(id: 'stats', name: 'Statistics', icon: 'calculate', masteryScore: 0.38, totalLessons: 25, completedLessons: 9, studyMinutes: 180, color: '#EF5350'),
    SubjectModel(id: 'kannada', name: 'Kannada / Regional', icon: 'menu_book', masteryScore: 0.65, totalLessons: 20, completedLessons: 13, studyMinutes: 150, color: '#66BB6A'),
  ];

  // ── Engineering Subjects (B.E / B.Tech) ──
  static const List<SubjectModel> _engineeringSubjects = [
    SubjectModel(id: 'dsa', name: 'Data Structures & Algorithms', icon: 'computer', masteryScore: 0.65, totalLessons: 65, completedLessons: 42, studyMinutes: 880, color: '#C8FF00'),
    SubjectModel(id: 'electronics', name: 'Digital Electronics', icon: 'science', masteryScore: 0.42, totalLessons: 48, completedLessons: 20, studyMinutes: 380, color: '#00E676'),
    SubjectModel(id: 'eng_math', name: 'Engineering Mathematics', icon: 'calculate', masteryScore: 0.58, totalLessons: 55, completedLessons: 32, studyMinutes: 720, color: '#448AFF'),
    SubjectModel(id: 'mechanics', name: 'Engineering Mechanics', icon: 'science', masteryScore: 0.50, totalLessons: 42, completedLessons: 21, studyMinutes: 450, color: '#FFB800'),
    SubjectModel(id: 'dbms', name: 'Database Management', icon: 'computer', masteryScore: 0.72, totalLessons: 35, completedLessons: 25, studyMinutes: 400, color: '#FF4D4D'),
    SubjectModel(id: 'os', name: 'Operating Systems', icon: 'computer', masteryScore: 0.55, totalLessons: 40, completedLessons: 22, studyMinutes: 360, color: '#E040FB'),
    SubjectModel(id: 'cn', name: 'Computer Networks', icon: 'computer', masteryScore: 0.40, totalLessons: 38, completedLessons: 15, studyMinutes: 280, color: '#26C6DA'),
    SubjectModel(id: 'oop', name: 'Object Oriented Programming', icon: 'computer', masteryScore: 0.78, totalLessons: 30, completedLessons: 23, studyMinutes: 340, color: '#FFA726'),
    SubjectModel(id: 'signals', name: 'Signals & Systems', icon: 'science', masteryScore: 0.35, totalLessons: 45, completedLessons: 16, studyMinutes: 300, color: '#EF5350'),
    SubjectModel(id: 'toc', name: 'Theory of Computation', icon: 'computer', masteryScore: 0.30, totalLessons: 32, completedLessons: 10, studyMinutes: 200, color: '#66BB6A'),
  ];


  // ── Diagnostic Questions ──
  static const List<QuestionModel> mathQuestions = [
    // Easy
    QuestionModel(
      id: 'mq1', subjectId: 'math', topic: 'Arithmetic',
      difficulty: QuestionDifficulty.easy,
      question: 'What is 15 × 12?',
      options: ['170', '180', '190', '200'],
      correctIndex: 1,
      explanation: '15 × 12 = 15 × 10 + 15 × 2 = 150 + 30 = 180',
    ),
    QuestionModel(
      id: 'mq2', subjectId: 'math', topic: 'Fractions',
      difficulty: QuestionDifficulty.easy,
      question: 'What is ½ + ¼?',
      options: ['¾', '⅓', '½', '⅔'],
      correctIndex: 0,
      explanation: '½ + ¼ = 2/4 + 1/4 = 3/4 = ¾',
    ),
    QuestionModel(
      id: 'mq3', subjectId: 'math', topic: 'Percentages',
      difficulty: QuestionDifficulty.easy,
      question: 'What is 25% of 200?',
      options: ['25', '40', '50', '75'],
      correctIndex: 2,
      explanation: '25% of 200 = 0.25 × 200 = 50',
    ),
    QuestionModel(
      id: 'mq4', subjectId: 'math', topic: 'Arithmetic',
      difficulty: QuestionDifficulty.easy,
      question: 'What is the square root of 144?',
      options: ['10', '11', '12', '14'],
      correctIndex: 2,
      explanation: '12 × 12 = 144, so √144 = 12',
    ),
    QuestionModel(
      id: 'mq5', subjectId: 'math', topic: 'Geometry',
      difficulty: QuestionDifficulty.easy,
      question: 'How many sides does a hexagon have?',
      options: ['5', '6', '7', '8'],
      correctIndex: 1,
      explanation: 'A hexagon has 6 sides (hex = six).',
    ),
    // Medium
    QuestionModel(
      id: 'mq6', subjectId: 'math', topic: 'Algebra',
      difficulty: QuestionDifficulty.medium,
      question: 'If 3x + 7 = 22, what is x?',
      options: ['3', '4', '5', '6'],
      correctIndex: 2,
      explanation: '3x = 22 - 7 = 15, so x = 15/3 = 5',
    ),
    QuestionModel(
      id: 'mq7', subjectId: 'math', topic: 'Algebra',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the value of 2³ × 3²?',
      options: ['36', '54', '72', '108'],
      correctIndex: 2,
      explanation: '2³ = 8 and 3² = 9, so 8 × 9 = 72',
    ),
    QuestionModel(
      id: 'mq8', subjectId: 'math', topic: 'Geometry',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the area of a triangle with base 10 and height 6?',
      options: ['16', '30', '60', '36'],
      correctIndex: 1,
      explanation: 'Area = ½ × base × height = ½ × 10 × 6 = 30',
    ),
    QuestionModel(
      id: 'mq9', subjectId: 'math', topic: 'Statistics',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the median of {3, 7, 9, 12, 15}?',
      options: ['7', '9', '9.2', '12'],
      correctIndex: 1,
      explanation: 'Ordered set has 5 elements; the middle (3rd) value is 9.',
    ),
    QuestionModel(
      id: 'mq10', subjectId: 'math', topic: 'Algebra',
      difficulty: QuestionDifficulty.medium,
      question: 'Simplify: (x² - 9) / (x - 3)',
      options: ['x + 3', 'x - 3', 'x² - 3', '3x'],
      correctIndex: 0,
      explanation: 'x² - 9 = (x+3)(x-3). Dividing by (x-3) gives x + 3.',
    ),
    // Hard
    QuestionModel(
      id: 'mq11', subjectId: 'math', topic: 'Calculus',
      difficulty: QuestionDifficulty.hard,
      question: 'What is the derivative of x³ + 2x?',
      options: ['3x² + 2', 'x² + 2', '3x + 2', '3x²'],
      correctIndex: 0,
      explanation: 'd/dx(x³) = 3x² and d/dx(2x) = 2, so derivative = 3x² + 2',
    ),
    QuestionModel(
      id: 'mq12', subjectId: 'math', topic: 'Trigonometry',
      difficulty: QuestionDifficulty.hard,
      question: 'What is sin²θ + cos²θ?',
      options: ['0', '1', '2', 'tanθ'],
      correctIndex: 1,
      explanation: 'The Pythagorean identity: sin²θ + cos²θ = 1',
    ),
    QuestionModel(
      id: 'mq13', subjectId: 'math', topic: 'Probability',
      difficulty: QuestionDifficulty.hard,
      question: 'Two dice are rolled. What is the probability of getting a sum of 7?',
      options: ['1/6', '5/36', '1/12', '7/36'],
      correctIndex: 0,
      explanation: 'There are 6 favorable outcomes out of 36 total: 6/36 = 1/6.',
    ),
    QuestionModel(
      id: 'mq14', subjectId: 'math', topic: 'Logarithms',
      difficulty: QuestionDifficulty.hard,
      question: 'What is log₂(64)?',
      options: ['4', '5', '6', '8'],
      correctIndex: 2,
      explanation: '2⁶ = 64, so log₂(64) = 6',
    ),
    QuestionModel(
      id: 'mq15', subjectId: 'math', topic: 'Sequences',
      difficulty: QuestionDifficulty.hard,
      question: 'What is the sum of the first 10 natural numbers?',
      options: ['45', '50', '55', '60'],
      correctIndex: 2,
      explanation: 'Sum = n(n+1)/2 = 10(11)/2 = 55',
    ),
  ];

  static const List<QuestionModel> scienceQuestions = [
    QuestionModel(
      id: 'sq1', subjectId: 'science', topic: 'Physics',
      difficulty: QuestionDifficulty.easy,
      question: 'What is the SI unit of force?',
      options: ['Watt', 'Joule', 'Newton', 'Pascal'],
      correctIndex: 2,
      explanation: 'Force is measured in Newtons (N), named after Isaac Newton.',
    ),
    QuestionModel(
      id: 'sq2', subjectId: 'science', topic: 'Chemistry',
      difficulty: QuestionDifficulty.easy,
      question: 'What is the chemical symbol for water?',
      options: ['H₂O', 'CO₂', 'NaCl', 'O₂'],
      correctIndex: 0,
      explanation: 'Water is composed of 2 hydrogen atoms and 1 oxygen atom: H₂O.',
    ),
    QuestionModel(
      id: 'sq3', subjectId: 'science', topic: 'Biology',
      difficulty: QuestionDifficulty.easy,
      question: 'What organelle is known as the powerhouse of the cell?',
      options: ['Nucleus', 'Ribosome', 'Mitochondria', 'Golgi body'],
      correctIndex: 2,
      explanation: 'Mitochondria generate most of the cell\'s ATP (energy).',
    ),
    QuestionModel(
      id: 'sq4', subjectId: 'science', topic: 'Physics',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the acceleration due to gravity on Earth?',
      options: ['8.9 m/s²', '9.8 m/s²', '10.2 m/s²', '11.0 m/s²'],
      correctIndex: 1,
      explanation: 'Standard gravitational acceleration on Earth is approximately 9.8 m/s².',
    ),
    QuestionModel(
      id: 'sq5', subjectId: 'science', topic: 'Chemistry',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the pH of a neutral solution?',
      options: ['0', '5', '7', '14'],
      correctIndex: 2,
      explanation: 'A pH of 7 is neutral. Below 7 is acidic, above 7 is basic.',
    ),
    QuestionModel(
      id: 'sq6', subjectId: 'science', topic: 'Biology',
      difficulty: QuestionDifficulty.medium,
      question: 'How many chromosomes do humans have?',
      options: ['23', '44', '46', '48'],
      correctIndex: 2,
      explanation: 'Humans have 46 chromosomes (23 pairs) in each somatic cell.',
    ),
    QuestionModel(
      id: 'sq7', subjectId: 'science', topic: 'Physics',
      difficulty: QuestionDifficulty.medium,
      question: 'What is Ohm\'s Law?',
      options: ['V = IR', 'F = ma', 'E = mc²', 'P = IV'],
      correctIndex: 0,
      explanation: 'Ohm\'s Law states that Voltage = Current × Resistance (V = IR).',
    ),
    QuestionModel(
      id: 'sq8', subjectId: 'science', topic: 'Chemistry',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the atomic number of Carbon?',
      options: ['4', '6', '8', '12'],
      correctIndex: 1,
      explanation: 'Carbon has 6 protons, so its atomic number is 6.',
    ),
    QuestionModel(
      id: 'sq9', subjectId: 'science', topic: 'Physics',
      difficulty: QuestionDifficulty.hard,
      question: 'What is the speed of light in a vacuum?',
      options: ['3 × 10⁶ m/s', '3 × 10⁸ m/s', '3 × 10¹⁰ m/s', '3 × 10¹² m/s'],
      correctIndex: 1,
      explanation: 'The speed of light in vacuum is approximately 3 × 10⁸ m/s.',
    ),
    QuestionModel(
      id: 'sq10', subjectId: 'science', topic: 'Biology',
      difficulty: QuestionDifficulty.hard,
      question: 'What enzyme unzips DNA during replication?',
      options: ['DNA Polymerase', 'Helicase', 'Ligase', 'Primase'],
      correctIndex: 1,
      explanation: 'Helicase unwinds and separates the two DNA strands.',
    ),
    QuestionModel(
      id: 'sq11', subjectId: 'science', topic: 'Chemistry',
      difficulty: QuestionDifficulty.hard,
      question: 'What is Avogadro\'s number?',
      options: ['6.022 × 10²¹', '6.022 × 10²³', '6.022 × 10²⁵', '6.022 × 10²⁰'],
      correctIndex: 1,
      explanation: 'Avogadro\'s number is 6.022 × 10²³ particles per mole.',
    ),
    QuestionModel(
      id: 'sq12', subjectId: 'science', topic: 'Physics',
      difficulty: QuestionDifficulty.hard,
      question: 'What is the unit of electrical resistance?',
      options: ['Ampere', 'Volt', 'Ohm', 'Coulomb'],
      correctIndex: 2,
      explanation: 'Electrical resistance is measured in Ohms (Ω).',
    ),
    QuestionModel(
      id: 'sq13', subjectId: 'science', topic: 'Biology',
      difficulty: QuestionDifficulty.easy,
      question: 'What gas do plants absorb during photosynthesis?',
      options: ['Oxygen', 'Nitrogen', 'Carbon Dioxide', 'Hydrogen'],
      correctIndex: 2,
      explanation: 'Plants absorb CO₂ and release O₂ during photosynthesis.',
    ),
    QuestionModel(
      id: 'sq14', subjectId: 'science', topic: 'Chemistry',
      difficulty: QuestionDifficulty.easy,
      question: 'What are the three states of matter?',
      options: ['Solid, Liquid, Gas', 'Hot, Cold, Warm', 'Earth, Water, Air', 'Metal, Wood, Plastic'],
      correctIndex: 0,
      explanation: 'The three common states of matter are solid, liquid, and gas.',
    ),
    QuestionModel(
      id: 'sq15', subjectId: 'science', topic: 'Physics',
      difficulty: QuestionDifficulty.medium,
      question: 'What is the formula for kinetic energy?',
      options: ['KE = mgh', 'KE = ½mv²', 'KE = Fd', 'KE = mc²'],
      correctIndex: 1,
      explanation: 'Kinetic energy = ½ × mass × velocity² (KE = ½mv²).',
    ),
  ];

  static List<QuestionModel> getQuestionsForSubject(String subjectId) {
    switch (subjectId) {
      case 'math':
        return mathQuestions;
      case 'science':
        return scienceQuestions;
      default:
        return mathQuestions; // Fallback
    }
  }

  // ── Recommended Content ──
  static const List<ContentModel> recommendedContent = [
    ContentModel(
      id: 'c1',
      title: 'Algebra Fundamentals',
      description: 'Master the basics of algebraic expressions and equations.',
      subjectId: 'math',
      topic: 'Algebra',
      type: ContentType.video,
      durationMinutes: 15,
      difficulty: 0.4,
      isRecommended: true,
    ),
    ContentModel(
      id: 'c2',
      title: 'Newton\'s Laws of Motion',
      description: 'Understand the three laws that govern all movement.',
      subjectId: 'science',
      topic: 'Physics',
      type: ContentType.article,
      durationMinutes: 10,
      difficulty: 0.5,
      isRecommended: true,
    ),
    ContentModel(
      id: 'c3',
      title: 'Trigonometry Quick Quiz',
      description: 'Test your understanding of sin, cos, and tan.',
      subjectId: 'math',
      topic: 'Trigonometry',
      type: ContentType.quiz,
      durationMinutes: 8,
      difficulty: 0.6,
      isRecommended: true,
    ),
    ContentModel(
      id: 'c4',
      title: 'Cell Biology Notes',
      description: 'Comprehensive notes on cell structure and functions.',
      subjectId: 'science',
      topic: 'Biology',
      type: ContentType.notes,
      durationMinutes: 20,
      difficulty: 0.3,
      isRecommended: true,
    ),
    ContentModel(
      id: 'c5',
      title: 'Essay Writing Masterclass',
      description: 'Learn structure, argumentation, and persuasive writing.',
      subjectId: 'english',
      topic: 'Writing',
      type: ContentType.video,
      durationMinutes: 25,
      difficulty: 0.5,
      isRecommended: true,
    ),
  ];

  // ── Notifications ──
  static const List<Map<String, String>> notifications = [
    {
      'title': 'Math Instructor',
      'message': 'Assignment 3 is now available for you to complete. Please ensure you submit it before the deadline on Friday.',
      'time': 'A few seconds ago',
      'icon': 'calculate',
    },
    {
      'title': 'Daily Learning Digest',
      'message': 'Here are 5 tips to boost your algebra problem-solving skills and understanding.',
      'time': 'Today',
      'icon': 'lightbulb',
    },
    {
      'title': 'Nexora Support Team',
      'message': 'Start your study journey with your first lesson today!',
      'time': 'Today',
      'icon': 'support_agent',
    },
  ];

  // ── Monthly Performance Data ──
  static const List<Map<String, dynamic>> monthlyPerformance = [
    {'month': 'Jan', 'lessons': 20, 'maxLessons': 30},
    {'month': 'Feb', 'lessons': 30, 'maxLessons': 30},
    {'month': 'Mar', 'lessons': 10, 'maxLessons': 30},
    {'month': 'Apr', 'lessons': 25, 'maxLessons': 30},
    {'month': 'May', 'lessons': 18, 'maxLessons': 30},
  ];

  // ── Dashboard Stats ──
  static const Map<String, dynamic> dashboardStats = {
    'coursesCount': 569,
    'coursesTotal': 1000,
    'assignmentsCount': 459,
    'assignmentsTotal': 1000,
    'completedCourses': 770,
    'completedAssignments': 150,
    'streakDays': 12,
    'todayTasksTotal': 8,
    'todayTasksCompleted': 2,
    'learningPace': 24,
  };

  // ── Chapter Data per Subject ──
  static const Map<String, List<Map<String, dynamic>>> _chaptersBySubject = {
    'math': [
      {'title': 'Introduction to Algebra', 'duration': '5 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Variables & Expressions', 'duration': '8 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Solving Linear Equations', 'duration': '10 min', 'isCompleted': false, 'progress': 0.6},
      {'title': 'Word Problems', 'duration': '12 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Practice & Review Quiz', 'duration': '15 min', 'isCompleted': false, 'progress': 0.0},
    ],
    'science': [
      {'title': 'Newton\'s Laws of Motion', 'duration': '8 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Work, Energy & Power', 'duration': '10 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Properties of Matter', 'duration': '6 min', 'isCompleted': false, 'progress': 0.4},
      {'title': 'Chemical Reactions', 'duration': '12 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Cell Biology Basics', 'duration': '10 min', 'isCompleted': false, 'progress': 0.0},
    ],
    'physics': [
      {'title': 'Kinematics', 'duration': '10 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Laws of Motion', 'duration': '12 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Work & Energy', 'duration': '8 min', 'isCompleted': false, 'progress': 0.5},
      {'title': 'Waves & Sound', 'duration': '14 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Electrostatics', 'duration': '16 min', 'isCompleted': false, 'progress': 0.0},
    ],
    'dsa': [
      {'title': 'Big O Notation', 'duration': '6 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Arrays & Linked Lists', 'duration': '12 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Stacks & Queues', 'duration': '10 min', 'isCompleted': false, 'progress': 0.7},
      {'title': 'Trees & Graphs', 'duration': '18 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Dynamic Programming', 'duration': '20 min', 'isCompleted': false, 'progress': 0.0},
    ],
    'eng_math': [
      {'title': 'Matrices & Determinants', 'duration': '10 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Differential Equations', 'duration': '14 min', 'isCompleted': false, 'progress': 0.5},
      {'title': 'Fourier Series', 'duration': '12 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Laplace Transforms', 'duration': '16 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Probability & Statistics', 'duration': '10 min', 'isCompleted': false, 'progress': 0.0},
    ],
  };

  static List<Map<String, dynamic>> getChaptersForSubject(String subjectId) {
    return _chaptersBySubject[subjectId] ?? [
      {'title': 'Introduction', 'duration': '5 min', 'isCompleted': true, 'progress': 1.0},
      {'title': 'Core Concepts', 'duration': '10 min', 'isCompleted': false, 'progress': 0.4},
      {'title': 'Advanced Topics', 'duration': '15 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Practice Problems', 'duration': '12 min', 'isCompleted': false, 'progress': 0.0},
      {'title': 'Assessment', 'duration': '20 min', 'isCompleted': false, 'progress': 0.0},
    ];
  }

  // ── Notification Items (rich, with read state) ──
  static final List<Map<String, dynamic>> notificationItems = [
    {
      'title': 'Math Instructor',
      'message': 'Assignment 3 is now available. Please submit before Friday.',
      'time': 'Just now',
      'icon': 'calculate',
      'isRead': false,
      'group': 'Today',
    },
    {
      'title': 'Daily Learning Digest',
      'message': '5 tips to boost your algebra problem-solving skills.',
      'time': '1h ago',
      'icon': 'lightbulb',
      'isRead': false,
      'group': 'Today',
    },
    {
      'title': 'Quiz Result',
      'message': 'You scored 85% on Physics: Motion Fundamentals. Great job!',
      'time': '3h ago',
      'icon': 'quiz',
      'isRead': true,
      'group': 'Today',
    },
    {
      'title': 'New Content Available',
      'message': 'Calculus — Integration by Parts is now in your library.',
      'time': 'Yesterday',
      'icon': 'auto_stories',
      'isRead': true,
      'group': 'Earlier',
    },
    {
      'title': 'Nexora Support Team',
      'message': 'Welcome! Start your study journey with your first lesson today.',
      'time': '2 days ago',
      'icon': 'support_agent',
      'isRead': true,
      'group': 'Earlier',
    },
    {
      'title': 'Streak Milestone',
      'message': 'Incredible! You\'ve maintained a 10-day learning streak! 🔥',
      'time': '3 days ago',
      'icon': 'emoji_events',
      'isRead': true,
      'group': 'Earlier',
    },
  ];
}
