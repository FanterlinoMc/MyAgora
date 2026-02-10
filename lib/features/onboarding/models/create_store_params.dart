// lib/features/onboarding/models/create_store_params.dart

/// Immutable parameters for store creation
///
/// This class encapsulates all the data needed to create a new store,
/// making the API clean and type-safe.
class CreateStoreParams {
  final String ownerId;
  final String name;
  final String category;
  final Map<String, dynamic> location;
  final String? phone;
  final String? email;
  final String? address;
  final String? city;
  final String? workingHours;
  final String? photoUrl;

  const CreateStoreParams({
    required this.ownerId,
    required this.name,
    required this.category,
    required this.location,
    this.phone,
    this.email,
    this.address,
    this.city,
    this.workingHours,
    this.photoUrl,
  });
}
