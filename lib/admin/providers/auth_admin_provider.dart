import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final isAdminProvider = StreamProvider<bool>((ref) async* {
  final user = await ref.watch(authStateChangesProvider.future);
  if (user == null) {
    yield false;
    return;
  }
  final token = await user.getIdTokenResult(true);
  if ((token.claims?['admin'] as bool?) == true) {
    yield true;
    return;
  }
  final doc =
      await FirebaseFirestore.instance.collection('admins').doc(user.uid).get();
  yield doc.exists == true;
});
