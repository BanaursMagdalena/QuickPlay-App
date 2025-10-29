import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/match.dart';
import '../services/match_service.dart';

class AvailableMatchesScreen extends StatefulWidget {
  const AvailableMatchesScreen({super.key});

  @override
  State<AvailableMatchesScreen> createState() => _AvailableMatchesScreenState();
}

class _AvailableMatchesScreenState extends State<AvailableMatchesScreen> {
  final _matchService = MatchService();
  List<Match> _matches = [];

  final _cityController = TextEditingController();
  String _selectedSport = '';
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  final List<String> _sportsList = [
    'fotbal',
    'volei',
    'tenis',
    'baschet',
    'ciclism',
    'alergare',
    'înot',
  ];

  bool _loading = false;
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;

  void _searchMatches() async {
    setState(() => _loading = true);

    final matches = await _matchService.getMatchesFiltered(
      city:
          _cityController.text.trim().isEmpty
              ? null
              : _cityController.text.trim(),
      sport:
          _selectedSport.trim().toLowerCase().isEmpty
              ? null
              : _selectedSport.trim(),
      dateFilter: _selectedDate,
      timeFilter: _selectedTime,
      excludeCreatorId: currentUserId,
    );

    final now = DateTime.now();

    // Filtrare locala, doar de azi in viitor
    final filteredMatches =
        matches.where((match) => match.date.isAfter(now)).toList();

    // cele care au loc mai rapid
    filteredMatches.sort((a, b) => a.date.compareTo(b.date));

    setState(() {
      _matches = filteredMatches;
      _loading = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _cityController.clear();
      _selectedSport = '';
      _selectedDate = null;
      _selectedTime = null;
    });
    _searchMatches();
  }

  @override
  void initState() {
    super.initState();
    _searchMatches();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Activități disponibile',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined, color: Colors.white),
            tooltip: 'Vezi pe hartă',
            onPressed: () {
              Navigator.pushNamed(context, '/nearby_matches');
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF388E3C), Color(0xFF18FFFF), Color(0xFFEA80FC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text(
                'Caută un meci potrivit',
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      offset: Offset(1, 1),
                      blurRadius: 3,
                      color: Colors.black38,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _cityController,
                            decoration: InputDecoration(
                              hintText: 'Oraș',
                              fillColor: Colors.white,
                              filled: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        DropdownButton<String?>(
                          value: _selectedSport.isEmpty ? null : _selectedSport,
                          hint: const Text("Sport"),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text("Oricare"),
                            ),
                            ..._sportsList.map(
                              (sport) => DropdownMenuItem(
                                value: sport,
                                child: Text(sport),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedSport = value ?? '';
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            _selectedDate == null
                                ? 'Alege ziua'
                                : '${_selectedDate!.day}.${_selectedDate!.month}.${_selectedDate!.year}',
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() => _selectedDate = picked);
                            }
                          },
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.access_time),
                          label: Text(
                            _selectedTime == null
                                ? 'Alege ora'
                                : '${_selectedTime!.hour}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
                          ),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.now(),
                            );
                            if (picked != null) {
                              setState(() => _selectedTime = picked);
                            }
                          },
                        ),
                        IconButton(
                          onPressed: _searchMatches,
                          icon: const Icon(Icons.search, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _resetFilters,
                      icon: const Icon(Icons.clear, color: Colors.white),
                      label: const Text(
                        'Resetează filtrele',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child:
                    _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _matches.isEmpty
                        ? const Center(
                          child: Text(
                            'Niciun meci găsit!',
                            style: TextStyle(color: Colors.white, fontSize: 18),
                          ),
                        )
                        : ListView.builder(
                          itemCount: _matches.length,
                          itemBuilder: (context, index) {
                            final match = _matches[index];
                            final bool alreadyRequested = match.joinRequests
                                .contains(currentUserId);
                            final bool alreadyJoined = match.players.contains(
                              currentUserId,
                            );
                            final bool isFull =
                                match.players.length >= match.maxPlayers;

                            return Container(
                              margin: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 16,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.white.withOpacity(0.85),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 6,
                                    offset: const Offset(2, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${match.sport} în ${match.city}',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${match.location}\n${match.date.day}.${match.date.month}.${match.date.year} - ${match.date.hour}:${match.date.minute.toString().padLeft(2, '0')}',
                                    style: GoogleFonts.poppins(fontSize: 15),
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF388E3C,
                                        ),
                                      ),
                                      onPressed:
                                          (alreadyJoined ||
                                                  alreadyRequested ||
                                                  isFull)
                                              ? null
                                              : () async {
                                                await FirebaseFirestore.instance
                                                    .collection('Matches')
                                                    .doc(match.id)
                                                    .update({
                                                      'joinRequests':
                                                          FieldValue.arrayUnion(
                                                            [currentUserId],
                                                          ),
                                                    });
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Cererea a fost trimisă către organizator!',
                                                    ),
                                                  ),
                                                );
                                                _searchMatches();
                                              },
                                      child: Text(
                                        alreadyJoined
                                            ? 'Ești înscris'
                                            : alreadyRequested
                                            ? 'Cerere trimisă'
                                            : isFull
                                            ? 'Plin'
                                            : 'Înscrie-te',
                                      ),
                                    ),
                                  ),
                                ],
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
}
