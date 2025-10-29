class MatchChat {
  final String matchId;
  final List<String> participantIds; // uid-urile celor acceptați
  final String matchTitle;

  MatchChat({
    required this.matchId,
    required this.participantIds,
    required this.matchTitle,
  });

  Map<String, dynamic> toMap() {
    return {'participantIds': participantIds, 'matchTitle': matchTitle};
  }

  factory MatchChat.fromMap(String matchId, Map<String, dynamic> map) {
    return MatchChat(
      matchId: matchId,
      participantIds: List<String>.from(map['participantIds'] ?? []),
      matchTitle: map['matchTitle'] ?? '',
    );
  }
}
