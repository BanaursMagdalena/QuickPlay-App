import 'package:cloud_firestore/cloud_firestore.dart';

class Match {
  final String id;
  final String sport;
  final String city;
  final String location;
  final DateTime date;
  final String creatorID;
  final List<String> players;
  final int maxPlayers;
  final List<String> joinRequests; // 🔁 Adăugat
  final double? latitude;
  final double? longitude;

  Match({
    required this.id,
    required this.sport,
    required this.city,
    required this.location,
    required this.date,
    required this.creatorID,
    required this.players,
    required this.maxPlayers,
    required this.joinRequests, // 🔁 Adăugat
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      'sport': sport,
      'city': city,
      'location': location,
      'date': date,
      'creatorID': creatorID,
      'players': players,
      'maxPlayers': maxPlayers,
      'joinRequests': joinRequests, // 🔁 Adăugat
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory Match.fromMap(String id, Map<String, dynamic> data) {
    return Match(
      id: id,
      sport: data['sport'],
      city: data['city'],
      location: data['location'],
      date: (data['date'] as Timestamp).toDate(),
      creatorID: data['creatorID'],
      players: List<String>.from(data['players']),
      maxPlayers: data['maxPlayers'],
      joinRequests: List<String>.from(data['joinRequests'] ?? []), // 🔁 Adăugat
      latitude: data['latitude']?.toDouble(),
      longitude: data['longitude']?.toDouble(),
    );
  }
}
