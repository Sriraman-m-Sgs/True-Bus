import 'package:flutter/foundation.dart';

class UserProfile {
  final String name;
  final String phone;
  final String location;
  final String email;
  final String pincode;
  final String city;
  final String district;
  final String state;
  final String area;
  final String address;
  final String imageUrl;
  final int? profilePercent;
  final bool profileDone;
  final String avatarAsset;
  final String? avatarFilePath;

  const UserProfile({
    this.name = '',
    this.phone = '',
    this.location = '',
    this.email = '',
    this.pincode = '',
    this.city = '',
    this.district = '',
    this.state = '',
    this.area = '',
    this.address = '',
    this.imageUrl = '',
    this.profilePercent,
    this.profileDone = false,
    this.avatarAsset =
        'Assets/traveller_module/profile_assets/example_image_5.png',
    this.avatarFilePath,
  });

  UserProfile copyWith({
    String? name,
    String? phone,
    String? location,
    String? email,
    String? pincode,
    String? city,
    String? district,
    String? state,
    String? area,
    String? address,
    String? imageUrl,
    int? profilePercent,
    bool clearProfilePercent = false,
    bool? profileDone,
    String? avatarAsset,
    String? avatarFilePath,
    bool clearAvatarFilePath = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      email: email ?? this.email,
      pincode: pincode ?? this.pincode,
      city: city ?? this.city,
      district: district ?? this.district,
      state: state ?? this.state,
      area: area ?? this.area,
      address: address ?? this.address,
      imageUrl: imageUrl ?? this.imageUrl,
      profilePercent: clearProfilePercent
          ? null
          : (profilePercent ?? this.profilePercent),
      profileDone: profileDone ?? this.profileDone,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      avatarFilePath: clearAvatarFilePath
          ? null
          : (avatarFilePath ?? this.avatarFilePath),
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

  static void updateLocationDetails({
    required String pincode,
    required String city,
    required String district,
    required String state,
    String? area,
  }) {
    final trimmedArea = area?.trim() ?? '';
    final resolvedLocation = trimmedArea.isNotEmpty
        ? trimmedArea
        : (city.trim().isNotEmpty ? city.trim() : district.trim());
    profile.value = profile.value.copyWith(
      pincode: pincode.trim(),
      city: city.trim(),
      district: district.trim(),
      state: state.trim(),
      area: trimmedArea,
      location: resolvedLocation,
    );
  }

  static void updateProfile({
    required String name,
    required String phone,
    required String location,
    String? email,
    String? pincode,
    String? city,
    String? district,
    String? state,
    String? area,
    String? address,
    String? imageUrl,
    int? profilePercent,
    bool? profileDone,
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
      pincode: pincode != null ? pincode.trim() : profile.value.pincode,
      city: city != null ? city.trim() : profile.value.city,
      district: district != null ? district.trim() : profile.value.district,
      state: state != null ? state.trim() : profile.value.state,
      area: area != null ? area.trim() : profile.value.area,
      address: address != null ? address.trim() : profile.value.address,
      imageUrl: imageUrl != null ? imageUrl.trim() : profile.value.imageUrl,
      profilePercent: profilePercent ?? profile.value.profilePercent,
      profileDone: profileDone ?? profile.value.profileDone,
      avatarAsset: avatarAsset ?? profile.value.avatarAsset,
      avatarFilePath: avatarFilePath ?? profile.value.avatarFilePath,
    );
  }

  static void reset() {
    profile.value = const UserProfile();
  }
}
