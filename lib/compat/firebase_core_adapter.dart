class Firebase {
  static final List<FirebaseApp> apps = [];
  
  static FirebaseApp app() => FirebaseApp();

  static Future<void> initializeApp({dynamic options}) async {
    if (apps.isEmpty) apps.add(FirebaseApp());
  }
}

class FirebaseApp {}

class FirebaseOptions {
  final String apiKey;
  final String appId;
  final String messagingSenderId;
  final String projectId;
  
  FirebaseOptions({
    required this.apiKey,
    required this.appId,
    required this.messagingSenderId,
    required this.projectId,
  });
}
