import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/feedback_model.dart';
import '../services/feedback_service.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  String? selectedMatchId;
  String? selectedMatchName;
  String? selectedPlayerUid;
  double rating = 3;
  final feedbackController = TextEditingController();
  final currentUserId = FirebaseAuth.instance.currentUser!.uid;

  List<Map<String, String>> myMatches = [];
  List<Map<String, String>> matchPlayers = [];

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    final now = DateTime.now();

    final snap =
        await FirebaseFirestore.instance
            .collection('Matches')
            .where('players', arrayContains: currentUserId)
            .get();

    final List<Map<String, String>> eligibleMatches = [];

    for (final doc in snap.docs) {
      final data = doc.data();
      final Timestamp? ts = data['date'];
      if (ts == null || ts.toDate().isAfter(now))
        continue; // doar meciuri trecute

      final List<dynamic> players = data['players'] ?? [];

      bool hasUnratedPlayer = false;

      for (String uid in players.where((uid) => uid != currentUserId)) {
        final existing =
            await FirebaseFirestore.instance
                .collection('feedback')
                .where('fromUserId', isEqualTo: currentUserId)
                .where('toUserId', isEqualTo: uid)
                .where('matchId', isEqualTo: doc.id)
                .limit(1)
                .get();

        if (existing.docs.isEmpty) {
          hasUnratedPlayer = true;
          break; // dacă găsim măcar un jucător valid, păstrăm meciul
        }
      }

      if (hasUnratedPlayer) {
        eligibleMatches.add({
          'id': doc.id,
          'name': '${data['sport']} - ${data['location']}',
        });
      }
    }

    setState(() {
      myMatches = eligibleMatches;
    });
  }

  Future<void> _loadPlayersForMatch(String matchId) async {
    final doc =
        await FirebaseFirestore.instance
            .collection('Matches')
            .doc(matchId)
            .get();

    final List<dynamic> players = doc.data()?['players'] ?? [];
    final List<Map<String, String>> loadedPlayers = [];

    for (String uid in players.where((uid) => uid != currentUserId)) {
      // verificam dacă există deja feedback de la userul curent către acest jucator in acest meci
      final existing =
          await FirebaseFirestore.instance
              .collection('feedback')
              .where('fromUserId', isEqualTo: currentUserId)
              .where('toUserId', isEqualTo: uid)
              .where('matchId', isEqualTo: matchId)
              .limit(1)
              .get();

      if (existing.docs.isEmpty) {
        final userSnap =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();

        if (userSnap.exists) {
          loadedPlayers.add({'uid': uid, 'name': userSnap['name'] ?? 'Anonim'});
        }
      }
    }

    setState(() {
      matchPlayers = loadedPlayers;
      selectedPlayerUid = null;
    });
  }

  Future<void> _submitFeedback() async {
    if (selectedMatchId == null || selectedPlayerUid == null) return;

    final feedback = FeedbackModel(
      fromUserId: currentUserId,
      toUserId: selectedPlayerUid!,
      matchId: selectedMatchId!,
      text: feedbackController.text.trim(),
      rating: rating.toInt(),
      timestamp: DateTime.now(),
    );

    await FeedbackService.sendFeedback(feedback);

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Feedback trimis cu succes!')));

    setState(() {
      selectedMatchId = null;
      selectedMatchName = null;
      selectedPlayerUid = null;
      matchPlayers = [];
      feedbackController.clear();
      rating = 3;
    });
  }

  Widget _buildButtonGroup({
    required List<Map<String, String>> options,
    required String? selectedId,
    required Function(String id, String name) onTap,
  }) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children:
          options.map((opt) {
            final isSelected =
                selectedId == opt['id'] || selectedId == opt['uid'];
            return GestureDetector(
              onTap: () => onTap(opt['id'] ?? opt['uid']!, opt['name']!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? Colors.white.withOpacity(0.9)
                          : Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? Colors.teal : Colors.white,
                    width: 2,
                  ),
                  boxShadow: [
                    if (isSelected)
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(2, 2),
                      ),
                  ],
                ),
                child: Text(
                  opt['name']!,
                  style: TextStyle(
                    fontSize: 16,
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF388E3C),
        title: const Text('Feedback'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF388E3C), Color(0xFF18FFFF), Color(0xFFEA80FC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Oferă feedback',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (myMatches.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Nu există meciuri la care ai participat și poți da recenzie.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),

                          // Card meciuri
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child:
                                myMatches.isNotEmpty
                                    ? Card(
                                      key: const ValueKey('matches-card'),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 6,
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Selectează un meci:',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            _buildButtonGroup(
                                              options: myMatches,
                                              selectedId: selectedMatchId,
                                              onTap: (id, name) {
                                                setState(() {
                                                  selectedMatchId = id;
                                                  selectedMatchName = name;
                                                  selectedPlayerUid = null;
                                                });
                                                _loadPlayersForMatch(id);
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    : const SizedBox.shrink(),
                          ),

                          const SizedBox(height: 20),

                          // Card jucători
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child:
                                selectedMatchId != null &&
                                        matchPlayers.isNotEmpty
                                    ? Card(
                                      key: const ValueKey('players-card'),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 6,
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Selectează un jucător:',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            _buildButtonGroup(
                                              options: matchPlayers,
                                              selectedId: selectedPlayerUid,
                                              onTap: (uid, name) {
                                                setState(
                                                  () => selectedPlayerUid = uid,
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    : const SizedBox.shrink(),
                          ),

                          const SizedBox(height: 20),

                          // Card feedback
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child:
                                selectedPlayerUid != null
                                    ? Card(
                                      key: const ValueKey('feedback-card'),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 6,
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Feedback:',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            TextField(
                                              controller: feedbackController,
                                              maxLines: 4,
                                              decoration: InputDecoration(
                                                hintText:
                                                    'Scrie aici ce părere ai...',
                                                filled: true,
                                                fillColor: Colors.grey[100],
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  borderSide: BorderSide.none,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            const Text(
                                              'Rating:',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: List.generate(5, (
                                                index,
                                              ) {
                                                return IconButton(
                                                  onPressed:
                                                      () => setState(
                                                        () =>
                                                            rating =
                                                                index + 1.0,
                                                      ),
                                                  icon: Icon(
                                                    Icons.star,
                                                    color:
                                                        index < rating
                                                            ? Colors.amber
                                                            : Colors.grey,
                                                    size: 30,
                                                  ),
                                                );
                                              }),
                                            ),
                                            const SizedBox(height: 10),
                                            Center(
                                              child: ElevatedButton(
                                                onPressed: _submitFeedback,
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.teal,
                                                  foregroundColor: Colors.white,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 40,
                                                        vertical: 15,
                                                      ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          30,
                                                        ),
                                                  ),
                                                ),
                                                child: const Text(
                                                  'Trimite Feedback',
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
