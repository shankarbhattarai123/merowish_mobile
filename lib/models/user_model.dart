class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String? profilePictureUrl;
  final String? mobileNumber;
  final String? dateOfBirth;
  final String? gender;
  final String? salutation;
  final String? userCode;
  final String? addressCode;
  final String? referCode;
  final String? membership;
  final double meroCredits;
  final int ordersCount;
  final int wishlistCount;
  final int addressesCount;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.profilePictureUrl,
    this.mobileNumber,
    this.dateOfBirth,
    this.gender,
    this.salutation,
    this.userCode,
    this.addressCode,
    this.referCode,
    this.membership,
    this.meroCredits = 0,
    this.ordersCount = 0,
    this.wishlistCount = 0,
    this.addressesCount = 0,
  });

  String get name => fullName;
  String? get avatar => profilePictureUrl;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    String? profilePictureUrl = json['profile_picture_url'] ??
        json['profilePictureUrl'] ??
        json['avatar_url'] ??
        json['avatar'];

    if (profilePictureUrl != null &&
        profilePictureUrl.isNotEmpty &&
        !profilePictureUrl.startsWith('http')) {
      // Ensure leading slash
      if (!profilePictureUrl.startsWith('/')) {
        profilePictureUrl = '/$profilePictureUrl';
      }
      profilePictureUrl = 'https://merowish.com.np$profilePictureUrl';
    } else if (profilePictureUrl != null &&
        profilePictureUrl.startsWith('http://')) {
      profilePictureUrl = profilePictureUrl.replaceFirst('http://', 'https://');
    }

    final stats =
        json['statistics'] ?? json['stats'] ?? json['summary'] ?? json;

    return UserModel(
      id: (json['id'] ?? '').toString(),
      fullName: json['full_name'] ?? json['fullName'] ?? json['name'] ?? 'User',
      email: json['email'] ?? '',
      profilePictureUrl: profilePictureUrl,
      mobileNumber:
          json['mobile_number'] ?? json['mobileNumber'] ?? json['mobile'],
      dateOfBirth: json['date_of_birth'] ?? json['dateOfBirth'] ?? json['dob'],
      gender: json['gender'],
      salutation: json['salutation'],
      userCode: json['user_code'],
      addressCode: json['address_code'],
      referCode: json['refer_code'],
      membership: json['membership'],
      meroCredits:
          (stats['mero_credits'] ?? stats['credits'] ?? json['credits'] ?? 0)
              .toDouble(),
      ordersCount:
          int.tryParse(
            stats['orders_count']?.toString() ??
                stats['total_orders']?.toString() ??
                '0',
          ) ??
          0,
      wishlistCount:
          int.tryParse(stats['wishlist_count']?.toString() ?? '0') ?? 0,
      addressesCount:
          int.tryParse(
            stats['addresses_count']?.toString() ??
                stats['total_addresses']?.toString() ??
                '0',
          ) ??
          0,
    );
  }
}
