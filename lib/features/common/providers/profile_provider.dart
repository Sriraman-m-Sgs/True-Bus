import 'package:flutter/foundation.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';

/// Shared user profile state across Traveller, Owner, and Profile screens.
/// Synchronizes with [UserProfileService.profile] so auth and domain updates stay consistent.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider() {
    UserProfileService.profile.addListener(_onExternalProfileChanged);
  }

  UserProfile get profile => UserProfileService.profile.value;

  String get displayName =>
      profile.name.isNotEmpty ? profile.name : 'True Travels User';

  String get firstName {
    final trimmed = profile.name.trim();
    if (trimmed.isEmpty) return 'User';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get phone =>
      profile.phone.isNotEmpty ? profile.phone : '+91 8012312321';

  String get location =>
      profile.location.isNotEmpty ? profile.location : 'Not set';

  String get email =>
      profile.email.isNotEmpty ? profile.email : 'Not provided';

  String get initials {
    final parts = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TT';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void setPhone(String phone) {
    UserProfileService.setPhone(phone);
  }

  void updateProfile({
    required String name,
    required String phone,
    required String location,
    String? email,
    String? avatarAsset,
    String? avatarFilePath,
  }) {
    UserProfileService.updateProfile(
      name: name,
      phone: phone,
      location: location,
      email: email,
      avatarAsset: avatarAsset,
      avatarFilePath: avatarFilePath,
    );
  }

  void reset() {
    UserProfileService.reset();
  }

  void _onExternalProfileChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    UserProfileService.profile.removeListener(_onExternalProfileChanged);
    super.dispose();
  }
}

