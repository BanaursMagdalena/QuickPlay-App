class AppUser {
  final String uid;
  final String name;
  final String email;
  final int age;
  final String description;
  final List<String> sports;
  final String imageUrl;
  final int ratingTotal;
  final int ratingCount;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.age,
    required this.description,
    required this.sports,
    required this.imageUrl,
    required this.ratingTotal,
    required this.ratingCount,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'age': age,
      'description': description,
      'sports': sports,
      'imageUrl': imageUrl,
      'ratingTotal': ratingTotal,
      'ratingCount': ratingCount,
    };
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      name: data['name'],
      email: data['email'],
      age: data['age'],
      description: data['description'],
      sports: List<String>.from(data['sports']),
      imageUrl: data['imageUrl'],
      ratingTotal: data['ratingTotal'] ?? 5,
      ratingCount: data['ratingCount'] ?? 1,
    );
  }

  AppUser copyWith({
    String? name,
    String? email,
    int? age,
    String? description,
    List<String>? sports,
    String? imageUrl,
    int? ratingTotal,
    int? ratingCount,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      description: description ?? this.description,
      sports: sports ?? this.sports,
      imageUrl: imageUrl ?? this.imageUrl,
      ratingTotal: ratingTotal ?? this.ratingTotal,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }
}
