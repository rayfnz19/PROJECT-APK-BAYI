class ProfileModel {
  final String id;
  final String? fullName; // account holder's own display name, from sign-up
  final String? email;

  // Optional, generic parent name - not tied to father/mother, and no
  // birth date. Just enough to personalize copy/features without asking
  // for more than needed.
  final String? parentName;

  const ProfileModel({
    required this.id,
    this.fullName,
    this.email,
    this.parentName,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'].toString(),
      fullName: map['full_name'],
      email: map['email'],
      parentName: map['parent_name'],
    );
  }
}
