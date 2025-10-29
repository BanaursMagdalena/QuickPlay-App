import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  AppUser? _user;
  bool _loading = true;
  bool _isEditing = false;
  int _matchesPlayed = 0;
  List<Map<String, dynamic>> _feedbacks = [];

  File? _newImage;
  final _descController = TextEditingController();
  final List<String> _allSports = [
    'Fotbal',
    'Baschet',
    'Volei',
    'Tenis',
    'Înot',
    'Alergare',
    'Ciclism',
  ];
  final List<String> _selectedSports = [];

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = snap.data()!;
    final user = AppUser.fromMap(uid, data);

    final feedbackSnap =
        await FirebaseFirestore.instance
            .collection('feedback')
            .where('toUserId', isEqualTo: uid)
            .get();

    int totalRating = 0;
    int feedbackCount = 0;
    List<Map<String, dynamic>> feedbacksList = [];

    final feedbackFutures = feedbackSnap.docs.map((doc) async {
      try {
        final data = doc.data();
        totalRating += (data['rating'] ?? 0) as int;
        feedbackCount++;

        final userSnap =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(data['fromUserId'])
                .get();

        return {
          'author': userSnap.data()?['name'] ?? 'Anonim',
          'text': data['text'] ?? '',
          'rating': data['rating'] ?? 0,
        };
      } catch (_) {
        return {'author': 'Necunoscut', 'text': '', 'rating': 0};
      }
    });

    feedbacksList = await Future.wait(feedbackFutures);

    final matchSnap =
        await FirebaseFirestore.instance
            .collection('Matches')
            .where('players', arrayContains: uid)
            .get();

    int matchCount = 0;
    for (final doc in matchSnap.docs) {
      final date = (doc.data()['date'] as Timestamp).toDate();
      if (date.isBefore(DateTime.now())) matchCount++;
    }

    setState(() {
      _user = user.copyWith(
        ratingCount: feedbackCount > 0 ? feedbackCount : 1,
        ratingTotal: feedbackCount > 0 ? totalRating : 5,
      );
      _descController.text = user.description;
      _matchesPlayed = matchCount;
      _selectedSports.clear();
      _selectedSports.addAll(user.sports);
      _feedbacks = feedbacksList;
      _loading = false;
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => _newImage = File(img.path));
  }

  Future<void> _saveChanges() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    String imageUrl = _user!.imageUrl;

    if (_newImage != null) {
      final ref = FirebaseStorage.instance.ref().child(
        'profile_images/$uid.jpg',
      );
      await ref.putFile(_newImage!);
      imageUrl = await ref.getDownloadURL();
    }

    final updatedUser = _user!.copyWith(
      imageUrl: imageUrl,
      description: _descController.text.trim(),
      sports: _selectedSports,
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(updatedUser.toMap());

    setState(() {
      _user = updatedUser;
      _isEditing = false;
    });
  }

  void _selectSportsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final tempSelected = List<String>.from(_selectedSports);
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Alege maximum 3 sporturi"),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children:
                      _allSports.map((sport) {
                        final isSelected = tempSelected.contains(sport);
                        return CheckboxListTile(
                          title: Text(sport),
                          value: tempSelected.contains(sport),
                          onChanged: (val) {
                            setStateDialog(() {
                              if (val == true) {
                                if (!tempSelected.contains(sport) &&
                                    tempSelected.length < 3) {
                                  tempSelected.add(sport);
                                }
                              } else {
                                tempSelected.remove(sport);
                              }
                            });
                          },
                        );
                      }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Anulează"),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedSports
                        ..clear()
                        ..addAll(tempSelected);
                    });
                    Navigator.pop(context);
                  },
                  child: const Text("Confirmă"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showFeedbackList() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder:
          (context) => Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Recenzii primite",
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _feedbacks.length,
                      itemBuilder: (context, index) {
                        final fb = _feedbacks[index];
                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 3,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            title: Text(
                              fb['author'],
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(fb['text'], style: GoogleFonts.poppins()),
                                const SizedBox(height: 6),
                                Row(
                                  children: List.generate(
                                    5,
                                    (i) => Icon(
                                      Icons.star,
                                      size: 18,
                                      color:
                                          i < (fb['rating'] ?? 0)
                                              ? Colors.amber
                                              : Colors.grey[300],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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

  @override
  Widget build(BuildContext context) {
    final double rating =
        (_user?.ratingCount ?? 0) > 0
            ? _user!.ratingTotal / _user!.ratingCount
            : 0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Profilul meu",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF388E3C), Color(0xFF18FFFF), Color(0xFFEA80FC)],
          ),
        ),
        child: SafeArea(
          child:
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 30,
                    ),
                    children: [
                      // CONTINUTUL ECRANULUI (avatar, nume, descriere, sporturi, butoane etc.)
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _isEditing ? _pickImage : null,
                            child: CircleAvatar(
                              radius: 50,
                              backgroundImage:
                                  _newImage != null
                                      ? FileImage(_newImage!)
                                      : (_user!.imageUrl.isNotEmpty
                                              ? NetworkImage(_user!.imageUrl)
                                              : null)
                                          as ImageProvider?,
                              backgroundColor: Colors.white24,
                              child:
                                  _user!.imageUrl.isEmpty && _newImage == null
                                      ? const Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Colors.white,
                                      )
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _user!.name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: List.generate(
                                    5,
                                    (index) => Icon(
                                      Icons.star,
                                      color:
                                          index < rating.round()
                                              ? Colors.amber
                                              : Colors.white24,
                                      size: 22,
                                    ),
                                  ),
                                ),
                                Text(
                                  "${rating.toStringAsFixed(1)} / 5",
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.white70,
                                  ),
                                ),
                                Text(
                                  "Meciuri jucate: $_matchesPlayed",
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      _isEditing
                          ? TextField(
                            controller: _descController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white24,
                              hintText: "Scrie ceva despre tine...",
                              hintStyle: const TextStyle(color: Colors.white70),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            style: const TextStyle(color: Colors.white),
                          )
                          : Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _user!.description,
                              style: GoogleFonts.poppins(
                                color: const Color.fromARGB(255, 0, 0, 0),
                                fontSize: 18,
                              ),
                            ),
                          ),
                      const SizedBox(height: 30),
                      Text(
                        "Sporturi preferate:",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _isEditing
                          ? ElevatedButton(
                            onPressed: _selectSportsDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.pinkAccent,
                            ),
                            child: const Text("Selectează sporturile"),
                          )
                          : Wrap(
                            spacing: 10,
                            children:
                                _selectedSports
                                    .map(
                                      (sport) => Chip(
                                        label: Text(
                                          sport,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        backgroundColor: Colors.pinkAccent,
                                      ),
                                    )
                                    .toList(),
                          ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: _showFeedbackList,
                        icon: const Icon(Icons.reviews),
                        label: const Text("Vezi recenziile primite"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black87,
                          elevation: 5,
                          shadowColor: Colors.black45,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 16,
                          ),
                          textStyle: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      Center(
                        child: ElevatedButton.icon(
                          onPressed:
                              _isEditing
                                  ? _saveChanges
                                  : () => setState(() => _isEditing = true),
                          icon: Icon(_isEditing ? Icons.save : Icons.edit),
                          label: Text(
                            _isEditing ? "Salvează" : "Editează profilul",
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            elevation: 5,
                            shadowColor: Colors.black45,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 16,
                            ),
                            textStyle: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 50),
                    ],
                  ),
        ),
      ),
    );
  }
}
