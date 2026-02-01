import 'package:firebase_auth/firebase_auth.dart';
import '../Data/firestore_service.dart';

/// Global utility getters to maintain compatibility across the project
/// without needing to define these variables in every file.

String? get uid => FirebaseAuth.instance.currentUser?.uid;
String? get fUserP => FirebaseAuth.instance.currentUser?.photoURL;
String? get fUserN => FirebaseAuth.instance.currentUser?.displayName;
String? get fUserE => FirebaseAuth.instance.currentUser?.email;
String? get fUserPhone => FirebaseAuth.instance.currentUser?.phoneNumber;

final FirestoreService firestoreService = FirestoreService();
