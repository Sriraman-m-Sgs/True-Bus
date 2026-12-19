import 'package:flutter/foundation.dart';

class UserProfile {
  final String name;
  final String phone;
  final String location;
  final String email;
  final String avatarAsset;
  final String? avatarFilePath;

  const UserProfile({
    this.name = '',
    this.phone = '',
    this.location = '',
    this.email = '',
    this.avatarAsset = 'Assets/traveller_module/profile_assets/example_image_5.png',
    this.avatarFilePath,
  });

  UserProfile copyWith({
    String? name,
    String? phone,
    String? location,
    String? email,
    String? avatarAsset,
    String? avatarFilePath,
  }) {
    return UserProfile(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      email: email ?? this.email,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      avatarFilePath: avatarFilePath ?? this.avatarFilePath,
    );
  }
}

class UserProfileService {
  static final ValueNotifier<UserProfile> profile =
      ValueNotifier<UserProfile>(const UserProfile());

  static void setPhone(String phone) {
    profile.value = profile.value.copyWith(
      phone: phone.trim(),
    );
  }

  static void updateProfile({
    required String name,
    required String phone,
    required String location,
    String? email,
    String? avatarAsset,
    String? avatarFilePath,
  }) {
    profile.value = profile.value.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      location: location.trim(),
      email: (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : '',
      avatarAsset: avatarAsset ?? profile.value.avatarAsset,
      avatarFilePath: avatarFilePath ?? profile.value.avatarFilePath,
    );
  }

  static void reset() {
    profile.value = const UserProfile();
  }
}
