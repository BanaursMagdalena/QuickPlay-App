import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:first_app/models/chat_message_model.dart';
import 'package:first_app/models/match_chat_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Creează un chat nou pentru meci, dacă nu există deja.
  Future<void> createChatForMatch({
    required String matchId,
    required List<String> participantIds,
    required String matchTitle,
  }) async {
    final docRef = _firestore.collection('chats').doc(matchId);
    final doc = await docRef.get();

    if (!doc.exists) {
      await docRef.set({
        'participantIds': participantIds,
        'matchTitle': matchTitle,
      });
    }
  }

  /// Trimite un mesaj în chatul unui meci.
  Future<void> sendMessage({
    required String matchId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final message = ChatMessage(
      id: '', // Firestore va genera automat ID-ul
      senderId: senderId,
      senderName: senderName,
      text: text,
      timestamp: DateTime.now(),
    );

    await _firestore
        .collection('chats')
        .doc(matchId)
        .collection('messages')
        .add(message.toMap());
  }

  /// Ascultă în timp real mesajele din chat-ul unui meci.
  Stream<List<ChatMessage>> getMessages(String matchId) {
    return _firestore
        .collection('chats')
        .doc(matchId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) {
                return ChatMessage.fromMap(doc.id, doc.data());
              }).toList(),
        );
  }

  /// Verifică dacă un utilizator are acces la chatul meciului (doar cei acceptați)
  Future<bool> userHasAccess(String matchId, String userId) async {
    final doc = await _firestore.collection('chats').doc(matchId).get();
    if (!doc.exists) return false;

    final data = doc.data();
    if (data == null) return false;

    final participants = List<String>.from(data['participantIds'] ?? []);
    return participants.contains(userId);
  }

  /// Adaugă un utilizator nou în lista de participanți (la acceptarea cererii)
  Future<void> addUserToChat(String matchId, String userId) async {
    final docRef = _firestore.collection('chats').doc(matchId);
    await docRef.update({
      'participantIds': FieldValue.arrayUnion([userId]),
    });
  }
}
