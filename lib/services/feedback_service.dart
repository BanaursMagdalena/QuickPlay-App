import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/feedback_model.dart';

class FeedbackService {
  static final _firestore = FirebaseFirestore.instance;

  static Future<void> sendFeedback(FeedbackModel feedback) async {
    final feedbackRef = _firestore.collection('feedback');

    // 1. Adăugăm feedback-ul într-o colecție globală
    await feedbackRef.add(feedback.toMap());

    // 2. Actualizăm media și count-ul utilizatorului target
    final userRef = _firestore.collection('users').doc(feedback.toUserId);
    final userSnap = await userRef.get();
    final userData = userSnap.data()!;

    final int currentTotal = userData['ratingTotal'] ?? 0;
    final int currentCount = userData['ratingCount'] ?? 0;

    await userRef.update({
      'ratingTotal': currentTotal + feedback.rating,
      'ratingCount': currentCount + 1,
    });
  }

  // Pentru afișare în profil, opțional
  static Future<List<FeedbackModel>> getFeedbackForUser(String userId) async {
    final snapshot =
        await _firestore
            .collection('feedback')
            .where('toUserId', isEqualTo: userId)
            .orderBy('timestamp', descending: true)
            .get();

    return snapshot.docs.map((doc) {
      return FeedbackModel.fromMap(doc.data());
    }).toList();
  }
}
