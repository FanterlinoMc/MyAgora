import 'dart:io';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class FirebaseStorage {
  static final instance = FirebaseStorage();
  Reference ref() => Reference();
}

class Reference {
  final String path;
  final String bucket;

  Reference({this.path = '', this.bucket = 'media'});

  Reference child(String childPath) {
    return Reference(path: path.isEmpty ? childPath : '$path/$childPath', bucket: bucket);
  }

  Future<UploadTask> putFile(File file) async {
    final client = Supabase.instance.client;
    await client.storage.from(bucket).upload(path, file);
    return UploadTask(bucket, path);
  }

  Future<UploadTask> putData(Uint8List data) async {
    final client = Supabase.instance.client;
    await client.storage.from(bucket).uploadBinary(path, data);
    return UploadTask(bucket, path);
  }

  Future<String> getDownloadURL() async {
    final client = Supabase.instance.client;
    return client.storage.from(bucket).getPublicUrl(path);
  }
}

class UploadTask implements Future<UploadTaskSnapshot> {
  final String bucket;
  final String path;
  late final Future<UploadTaskSnapshot> _future;
  
  UploadTask(this.bucket, this.path) {
    _future = Future.value(UploadTaskSnapshot(Reference(path: path, bucket: bucket)));
  }

  Future<UploadTaskSnapshot> get whenCompleteTask => _future;
  Stream<UploadTaskSnapshot> get snapshotEvents => _future.asStream();

  @override
  Stream<UploadTaskSnapshot> asStream() => _future.asStream();

  @override
  Future<UploadTaskSnapshot> catchError(Function onError, {bool Function(Object error)? test}) => _future.catchError(onError, test: test);

  @override
  Future<S> then<S>(FutureOr<S> Function(UploadTaskSnapshot value) onValue, {Function? onError}) => _future.then(onValue, onError: onError);

  @override
  Future<UploadTaskSnapshot> timeout(Duration timeLimit, {FutureOr<UploadTaskSnapshot> Function()? onTimeout}) => _future.timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<UploadTaskSnapshot> whenComplete(FutureOr<void> Function() action) => _future.whenComplete(action);
}

class UploadTaskSnapshot {
  final Reference ref;
  final int bytesTransferred = 100;
  final int totalBytes = 100;
  UploadTaskSnapshot(this.ref);
}
