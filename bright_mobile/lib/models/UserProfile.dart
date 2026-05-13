class UserProfile {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String businessName;
  final String address;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.businessName,
    required this.address,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] ?? 0,
      name: json['name'] ?? 'User',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      role: json['role'] ?? 'customer',
      businessName: json['business_name'] ?? '',
      address: json['address'] ?? '',
    );
  }
}
