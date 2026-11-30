import '../../../core/errors/api_exception.dart';

class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.email,
    required this.name,
    required this.isActive,
    required this.createdAt,
  });

  final int id;
  final String email;
  final String name;
  final bool isActive;
  final DateTime createdAt;

  factory CurrentUser.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final id = json['id'];
    final email = json['email'];
    final name = json['name'];
    final isActive = json['is_active'];
    final createdAtValue = json['created_at'];
    final createdAt = createdAtValue is String
        ? DateTime.tryParse(createdAtValue)
        : null;

    if (id is! int ||
        email is! String ||
        email.isEmpty ||
        name is! String ||
        isActive is! bool ||
        createdAt == null) {
      throw ApiException.unexpectedResponse();
    }

    return CurrentUser(
      id: id,
      email: email,
      name: name,
      isActive: isActive,
      createdAt: createdAt,
    );
  }
}
