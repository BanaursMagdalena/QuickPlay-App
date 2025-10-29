import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/user_model.dart';

class UserService {
  final _userRef = FirebaseFirestore.instance.collection('users');

  Future<void> createUser(AppUser user) async {
    await _userRef.doc(user.uid).set(user.toMap());
  }

  Future<String> uploadProfileImage(File image, String uid) async {
    final ref = FirebaseStorage.instance.ref().child('user_images/$uid.jpg');
    await ref.putFile(image);
    return await ref.getDownloadURL();
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _userRef.doc(uid).get();
    if (doc.exists) {
      return AppUser.fromMap(uid, doc.data()!);
    }
    return null;
  }
}
