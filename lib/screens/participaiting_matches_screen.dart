import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ParticipatingMatchesScreen extends StatelessWidget {
  const ParticipatingMatchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = Timestamp.now();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF388E3C),
        title: const Text('Meciuri la care particip'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEA80FC), Color(0xFF18FFFF)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('Matches')
                  .where('players', arrayContains: uid)
                  .where('date', isGreaterThan: now)
                  .orderBy('date')
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text("Nu participi la niciun meci viitor."),
              );
            }

            return ListView.builder(
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final match = docs[index].data() as Map<String, dynamic>;
                final dateTime = (match['date'] as Timestamp).toDate();

                return Card(
                  margin: const EdgeInsets.symmetric(
                    vertical: 8.0,
                    horizontal: 16.0,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                  child: ListTile(
                    title: Text('${match['sport']} @ ${match['location']}'),
                    subtitle: Text(
                      '${dateTime.day}/${dateTime.month} '
                      '- ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
