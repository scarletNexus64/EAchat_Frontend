
class ProfileSettings {
  final String? bio;
  final String? accountType;
  final String? email;
  final String? mobileNumber;
  final List<int>? categoryIds;
  final bool emailVerified;
  final bool phoneVerified;
  final String? profileImage;
  final String username;
  final String firstname;
  final String lastname;
  final bool emailIsRegistrationMethod;
  final bool phoneIsRegistrationMethod;

  ProfileSettings({
    this.bio,
    this.accountType,
    this.email,
    this.mobileNumber,
    this.categoryIds,
    this.emailVerified = false,
    this.phoneVerified = false,
    this.profileImage,
    required this.username,
    required this.firstname,
    required this.lastname,
    this.emailIsRegistrationMethod = false,
    this.phoneIsRegistrationMethod = false,
  });

  factory ProfileSettings.fromJson(Map<String, dynamic> json) {
    List<int>? categories;
    if (json['categories'] != null) {
      categories = (json['categories'] as List)
          .map((cat) => cat['id'] as int)
          .toList();
    }

    return ProfileSettings(
      bio: json['bio'],
      accountType: json['accountType'],
      email: json['email'],
      mobileNumber: json['mobile_number'],
      categoryIds: categories,
      emailVerified: json['is_email_verified'] ?? false,
      phoneVerified: json['is_phone_verified'] ?? false,
      emailIsRegistrationMethod: json['email_is_registration_method'] ?? false,
      phoneIsRegistrationMethod: json['phone_is_registration_method'] ?? false,
      profileImage: json['profile'],
      username: json['username'] ?? '',
      firstname: json['firstname'] ?? '',
      lastname: json['lastname'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (bio != null) data['bio'] = bio;
    if (accountType != null) data['accountType'] = accountType;
    if (email != null) data['email'] = email;
    if (mobileNumber != null) data['mobile_number'] = mobileNumber;
    if (categoryIds != null) data['category_ids'] = categoryIds;
    
    return data;
  }

  ProfileSettings copyWith({
    String? bio,
    String? accountType,
    String? email,
    String? mobileNumber,
    List<int>? categoryIds,
    bool? emailVerified,
    bool? phoneVerified,
    bool? emailIsRegistrationMethod,
    bool? phoneIsRegistrationMethod,
    String? profileImage,
    String? username,
    String? firstname,
    String? lastname,
  }) {
    return ProfileSettings(
      bio: bio ?? this.bio,
      accountType: accountType ?? this.accountType,
      email: email ?? this.email,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      categoryIds: categoryIds ?? this.categoryIds,
      emailVerified: emailVerified ?? this.emailVerified,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      emailIsRegistrationMethod: emailIsRegistrationMethod ?? this.emailIsRegistrationMethod,
      phoneIsRegistrationMethod: phoneIsRegistrationMethod ?? this.phoneIsRegistrationMethod,
      profileImage: profileImage ?? this.profileImage,
      username: username ?? this.username,
      firstname: firstname ?? this.firstname,
      lastname: lastname ?? this.lastname,
    );
  }
}

class VerificationResponse {
  final bool success;
  final String message;
  final String? token;
  final Map<String, dynamic>? verificationStatus;
  
  VerificationResponse({
    required this.success,
    required this.message,
    this.token,
    this.verificationStatus,
  });
  
  factory VerificationResponse.fromJson(Map<String, dynamic> json) {
    return VerificationResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? 'Aucun message',
      token: json['token'],
      verificationStatus: json['verification_status'] as Map<String, dynamic>?,
    );
  }
}