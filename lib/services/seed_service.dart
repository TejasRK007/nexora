import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/utils/dummy_data.dart';
import '../shared/models/subject_model.dart';

class SeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> seedDatabase() async {
    final batch = _firestore.batch();

    // 1. Seed Subjects (from all levels to make sure we have everything)
    final allSubjects = [
      ..._getPu(),
      ..._getEngineering(),
      ..._getMedical(),
    ];
    
    // Use a Set to avoid duplicates if any IDs overlap
    final Map<String, SubjectModel> uniqueSubjects = {};
    for (var s in allSubjects) {
      uniqueSubjects[s.id] = s;
    }

    for (var subject in uniqueSubjects.values) {
      final docRef = _firestore.collection('subjects').doc(subject.id);
      batch.set(docRef, subject.toMap());
      
      // 2. Seed Chapters for this subject
      final chapters = DummyData.getChaptersForSubject(subject.id);
      for (var chapter in chapters) {
        final chapterRef = _firestore.collection('chapters').doc();
        batch.set(chapterRef, {
          'subjectId': subject.id,
          'title': chapter['title'],
          'duration': chapter['duration'],
        });
      }
    }

    // 3. Seed Questions
    for (var question in DummyData.mathQuestions) {
      final docRef = _firestore.collection('questions').doc(question.id);
      batch.set(docRef, question.toMap());
    }
    for (var question in DummyData.scienceQuestions) {
      final docRef = _firestore.collection('questions').doc(question.id);
      batch.set(docRef, question.toMap());
    }

    // 4. Seed Content Library
    for (var content in DummyData.recommendedContent) {
      final docRef = _firestore.collection('content').doc(content.id);
      batch.set(docRef, content.toMap());
    }

    // Commit the batch
    await batch.commit();
  }
  
  // Helpers to get all dummy data since DummyData getters are private/filtered by level
  List<SubjectModel> _getPu() {
    DummyData.setEducationLevel(EducationLevel.pu);
    return DummyData.subjects;
  }
  
  List<SubjectModel> _getEngineering() {
    DummyData.setEducationLevel(EducationLevel.engineering);
    return DummyData.subjects;
  }
  
  List<SubjectModel> _getMedical() {
    DummyData.setEducationLevel(EducationLevel.medical);
    return DummyData.subjects;
  }
}
