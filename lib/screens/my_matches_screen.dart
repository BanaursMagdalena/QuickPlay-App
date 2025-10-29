import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MyMatchesScreen extends StatelessWidget {
  const MyMatchesScreen({super.key});

  void _showJoinRequestDialog(
    BuildContext context,
    Map<String, dynamic> userData,
    String userId,
    String matchId,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Cerere de la ${userData['name']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundImage:
                    userData['imageUrl'] != ''
                        ? NetworkImage(userData['imageUrl'])
                        : null,
                child:
                    userData['imageUrl'] == ''
                        ? const Icon(Icons.person)
                        : null,
              ),
              const SizedBox(height: 12),
              Text('Vârstă: ${userData['age']}'),
              const SizedBox(height: 8),
              Builder(
                builder: (_) {
                  double ratingTotal =
                      (userData['ratingTotal'] ?? 0).toDouble();
                  int ratingCount = (userData['ratingCount'] ?? 0);
                  double averageRating =
                      ratingCount > 0 ? ratingTotal / ratingCount : 5.0;

                  return Text(
                    'Rating: ${averageRating.toStringAsFixed(1)} / 5',
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Închide'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);

                final matchRef = FirebaseFirestore.instance
                    .collection('Matches')
                    .doc(matchId);
                final matchSnap = await matchRef.get();
                final matchData = matchSnap.data() as Map<String, dynamic>;

                final List<dynamic> players = List.from(matchData['players']);
                final List<dynamic> requests = List.from(
                  matchData['joinRequests'],
                );
                final int maxPlayers = matchData['maxPlayers'];

                if (players.length >= maxPlayers) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Meciul a atins numărul maxim de jucători.",
                      ),
                    ),
                  );
                  return;
                }

                players.add(userId);
                requests.remove(userId);

                await matchRef.update({
                  'players': players,
                  'joinRequests': requests,
                });

                final userRef = FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId);
                await userRef.update({'acceptedMatchNotification': matchId});

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Ai acceptat cererea lui ${userData['name']}',
                    ),
                  ),
                );
              },
              child: const Text('Acceptă'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // Aici poți adăuga logica de refuz
              },
              child: const Text('Refuză'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleRequests(
    BuildContext context,
    List<dynamic> requestIds,
    String matchId,
  ) async {
    for (final userId in requestIds) {
      final userSnap =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();
      if (userSnap.exists) {
        final userData = userSnap.data()!;
        _showJoinRequestDialog(context, userData, userId, matchId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFEA80FC), Color(0xFF6DF86A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 0,
        title: const Text(
          'Meciurile mele',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6DF86A),
        onPressed: () {
          Navigator.pushNamed(context, '/add_match');
        },
        child: const Icon(Icons.add),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEA80FC), Color(0xFF18FFFF)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Meciurile mele',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF388E3C),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('Matches')
                          .where('creatorID', isEqualTo: uid)
                          .orderBy('date')
                          .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text("Nu ai organizat niciun meci."),
                      );
                    }

                    final matches = snapshot.data!.docs;

                    return ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final doc = matches[index];
                        final match = doc.data() as Map<String, dynamic>;
                        final dateTime = (match['date'] as Timestamp).toDate();
                        final List<dynamic> joinRequests =
                            match['joinRequests'] ?? [];

                        return Card(
                          margin: const EdgeInsets.symmetric(
                            vertical: 8.0,
                            horizontal: 16.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 4,
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      match['sport'],
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Color.fromARGB(
                                          255,
                                          1,
                                          84,
                                          108,
                                        ), // Se potrivește perfect cu butonul
                                      ),
                                    ),

                                    Text(
                                      '${dateTime.day}/${dateTime.month} - ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      color: Colors.purple,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${match['location']} (${match['city']})',
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Cereri: ${joinRequests.length}',
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    if (joinRequests.isNotEmpty)
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color.fromARGB(
                                            255,
                                            244,
                                            109,
                                            242,
                                          ),
                                        ),
                                        onPressed: () {
                                          _handleRequests(
                                            context,
                                            joinRequests,
                                            doc.id,
                                          );
                                        },
                                        icon: const Icon(Icons.group),
                                        label: const Text('Vezi cereri'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
