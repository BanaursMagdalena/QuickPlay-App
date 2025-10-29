import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/match.dart';

class MatchService {
  final CollectionReference _matchRef = FirebaseFirestore.instance.collection(
    'Matches',
  );

  Future<List<Match>> getMatchesFiltered({
    String? sport,
    String? city,
    DateTime? dateFilter,
    TimeOfDay? timeFilter,
    String? excludeCreatorId,
  }) async {
    Query query = _matchRef;

    if (sport != null && sport.trim().isNotEmpty) {
      query = query.where('sport', isEqualTo: sport.trim().toLowerCase());
    }

    if (city != null && city.trim().isNotEmpty) {
      query = query.where('city', isEqualTo: city.trim());
    }

    if (dateFilter != null || timeFilter != null) {
      final now = DateTime.now();
      query = query.where('date', isGreaterThan: Timestamp.fromDate(now));
    }

    query = query.orderBy('date', descending: false);

    final snapshot = await query.get();

    List<Match> allMatches =
        snapshot.docs
            .map(
              (doc) =>
                  Match.fromMap(doc.id, doc.data() as Map<String, dynamic>),
            )
            .toList();

    if (excludeCreatorId != null && excludeCreatorId.isNotEmpty) {
      allMatches =
          allMatches
              .where((match) => match.creatorID != excludeCreatorId)
              .toList();
    }
    if (dateFilter != null) {
      final startOfDay = DateTime(
        dateFilter.year,
        dateFilter.month,
        dateFilter.day,
      );
      final endOfDay = startOfDay.add(const Duration(days: 1));

      allMatches =
          allMatches.where((match) {
            return match.date.isAfter(startOfDay) &&
                match.date.isBefore(endOfDay);
          }).toList();
    }

    if (timeFilter != null) {
      allMatches =
          allMatches.where((match) {
            final matchMinutes = match.date.hour * 60 + match.date.minute;
            final filterMinutes = timeFilter.hour * 60 + timeFilter.minute;
            return (matchMinutes - filterMinutes).abs() <= 30;
          }).toList();
    }

    allMatches.sort((a, b) => a.date.compareTo(b.date));

    return allMatches;
  }
}
