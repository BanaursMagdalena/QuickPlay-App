import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackModel {
  final String fromUserId;
  final String toUserId;
  final String matchId;
  final String text;
  final int rating;
  final DateTime timestamp;

  FeedbackModel({
    required this.fromUserId,
    required this.toUserId,
    required this.matchId,
    required this.text,
    required this.rating,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'matchId': matchId,
      'text': text,
      'rating': rating,
      'timestamp': timestamp,
    };
  }

  factory FeedbackModel.fromMap(Map<String, dynamic> map) {
    return FeedbackModel(
      fromUserId: map['fromUserId'],
      toUserId: map['toUserId'],
      matchId: map['matchId'],
      text: map['text'],
      rating: map['rating'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}
