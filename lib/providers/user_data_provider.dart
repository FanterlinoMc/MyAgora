import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple user data model
class UserData {
  final String uid;
  final String? displayName;
  final String? photoUrl;

  UserData({
    required this.uid,
    this.displayName,
    this.photoUrl,
  });

  factory UserData.fromMap(String uid, Map<String, dynamic> data) {
    return UserData(
      uid: uid,
      displayName: data['displayName'] as String?,
      photoUrl: data['photoURL'] as String?,
    );
  }
}

/// Fetch user data by UID from Firestore
final userDataProvider =
    FutureProvider.family<UserData, String>((ref, uid) async {
  try {
    final doc =
        await FirebaseFirestore.instance.collection('Users').doc(uid).get();
    if (doc.exists) {
      return UserData.fromMap(uid, doc.data() ?? {});
    }
    return UserData(uid: uid);
  } catch (e) {
    // Fallback: return basic user data with UID
    return UserData(uid: uid);
  }
});
