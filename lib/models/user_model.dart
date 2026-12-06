class UserModel {
  const UserModel({
    required this.email,
    required this.name,
    required this.role,
    required this.passwordHash,
    this.verified,
  });

  final String email;
  final String name;

  /// 'student' or 'guest'
  final String role;
  final String passwordHash;

  /// Manual override set by an admin. When null, the email domain decides.
  final bool? verified;

  bool get isStudent => role == 'student';

  bool isVerified(String domain) {
    if (!isStudent) return false;
    return verified ?? email.endsWith('@$domain');
  }

  UserModel copyWith({bool? verified}) => UserModel(
        email: email,
        name: name,
        role: role,
        passwordHash: passwordHash,
        verified: verified ?? this.verified,
      );

  Map<String, dynamic> toJson() => {
        'email': email,
        'name': name,
        'role': role,
        'h': passwordHash,
        'verified': verified,
      };

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        email: j['email'] as String,
        name: j['name'] as String,
        role: (j['role'] as String?) ?? 'student',
        passwordHash: (j['h'] as String?) ?? '',
        verified: j['verified'] as bool?,
      );
}
