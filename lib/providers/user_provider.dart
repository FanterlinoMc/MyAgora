import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository_providers.dart';

Stream<T> _userPollingStream<T>(
  Future<T> Function() loader, {
  Duration interval = const Duration(seconds: 15),
}) async* {
  yield await loader();
  yield* Stream.periodic(interval).asyncMap((_) => loader());
}

// User data provider
final userProvider =
    FutureProvider.family.autoDispose<Map<String, dynamic>?, String>(
  (ref, userId) async {
    final userRepository = ref.watch(userRepositoryProvider);
    return userRepository.getUserById(userId);
  },
);

// User by email provider
final userByEmailProvider =
    FutureProvider.family.autoDispose<Map<String, dynamic>?, String>(
  (ref, email) async {
    final userRepository = ref.watch(userRepositoryProvider);
    return userRepository.getUserByEmail(email);
  },
);

// Update user provider
final updateUserProvider = FutureProvider.family<void, UpdateUserParams>(
  (ref, params) async {
    final userRepository = ref.watch(userRepositoryProvider);
    await userRepository.updateUser(
      userId: params.userId,
      name: params.displayName,
      phone: params.phoneNumber,
      photoUrl: params.photoUrl,
      metadata: {
        if (params.bio != null) 'bio': params.bio,
        if (params.location != null) 'location': params.location,
      },
    );
    // Invalidate cache
    ref.invalidate(userProvider(params.userId));
  },
);

// User deactivation provider
final deactivateUserProvider = FutureProvider.family<void, String>(
  (ref, userId) async {
    final userRepository = ref.watch(userRepositoryProvider);
    await userRepository.deactivateUser(userId);
    ref.invalidate(userProvider(userId));
  },
);

// Search users provider
final searchUsersProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, query) async {
    final userRepository = ref.watch(userRepositoryProvider);
    return userRepository.searchUsers(query);
  },
);

final userStreamProvider =
    StreamProvider.family.autoDispose<Map<String, dynamic>?, String>(
  (ref, userId) {
    final userRepository = ref.watch(userRepositoryProvider);
    return _userPollingStream(() => userRepository.getUserById(userId));
  },
);

class UpdateUserParams {
  final String userId;
  final String? displayName;
  final String? photoUrl;
  final String? bio;
  final String? location;
  final String? phoneNumber;

  UpdateUserParams({
    required this.userId,
    this.displayName,
    this.photoUrl,
    this.bio,
    this.location,
    this.phoneNumber,
  });
}
