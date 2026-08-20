class User {
  final int? id;
  final String username;
  final String email;
  final String hashedPassword;
  final String salt;
  final DateTime createdAt;

  User({
    this.id,
    required this.username,
    required this.email,
    required this.hashedPassword,
    required this.salt,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'username': username,
        'email': email,
        'hashed_password': hashedPassword,
        'salt': salt,
        'created_at': createdAt.toIso8601String(),
      };

  factory User.fromMap(Map<String, dynamic> m) => User(
        id: m['id'],
        username: m['username'],
        email: m['email'],
        hashedPassword: m['hashed_password'],
        salt: m['salt'],
        createdAt: DateTime.parse(m['created_at']),
      );

  User copyWith({
    int? id,
    String? username,
    String? email,
    String? hashedPassword,
    String? salt,
    DateTime? createdAt,
  }) =>
      User(
        id: id ?? this.id,
        username: username ?? this.username,
        email: email ?? this.email,
        hashedPassword: hashedPassword ?? this.hashedPassword,
        salt: salt ?? this.salt,
        createdAt: createdAt ?? this.createdAt,
      );
}
