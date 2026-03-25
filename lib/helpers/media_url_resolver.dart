import 'package:supabase_flutter/supabase_flutter.dart';

const List<String> profileImageBuckets = <String>[
  'profile-images',
];

const List<String> storeImageBuckets = <String>[
  'store-images',
  'profile-images',
];

const List<String> productImageBuckets = <String>[
  'product-images',
];

const List<String> postMediaBuckets = <String>[
  'post-media',
  'posts',
];

const List<String> reviewImageBuckets = <String>[
  'review-images',
  'profile-images',
];

String resolveMediaUrl(
  dynamic value, {
  List<String> bucketCandidates = const <String>[],
}) {
  final raw = value?.toString().trim() ?? '';
  if (raw.isEmpty || raw == 'null') {
    return '';
  }

  if (raw.startsWith('data:') || raw.startsWith('blob:')) {
    return raw;
  }

  final uri = Uri.tryParse(raw);
  if (uri != null && uri.hasScheme) {
    return raw;
  }

  final normalized = raw.replaceFirst(RegExp(r'^/+'), '');
  final storagePrefix = 'storage/v1/object/public/';
  if (normalized.startsWith(storagePrefix)) {
    final relative = normalized.substring(storagePrefix.length);
    final slashIndex = relative.indexOf('/');
    if (slashIndex > 0) {
      final bucket = relative.substring(0, slashIndex);
      final path = relative.substring(slashIndex + 1);
      return _getPublicUrl(bucket, path);
    }
  }

  for (final bucket in bucketCandidates) {
    if (normalized.startsWith('$bucket/')) {
      return _getPublicUrl(bucket, normalized.substring(bucket.length + 1));
    }
  }

  for (final bucket in bucketCandidates) {
    final resolved = _getPublicUrl(bucket, normalized);
    if (resolved.isNotEmpty) {
      return resolved;
    }
  }

  return raw;
}

String _getPublicUrl(String bucket, String path) {
  final sanitizedPath = path.replaceFirst(RegExp(r'^/+'), '').trim();
  if (bucket.isEmpty || sanitizedPath.isEmpty) {
    return '';
  }

  try {
    return Supabase.instance.client.storage.from(bucket).getPublicUrl(sanitizedPath);
  } catch (_) {
    return '';
  }
}
