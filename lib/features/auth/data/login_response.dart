import '../../../core/errors/api_exception.dart';

class LoginResponse {
  const LoginResponse({
    required this.accessToken,
    required this.tokenType,
  });

  final String accessToken;
  final String tokenType;

  factory LoginResponse.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw ApiException.unexpectedResponse();
    }

    final accessToken = json['access_token'];
    final tokenType = json['token_type'];
    if (accessToken is! String ||
        accessToken.trim().isEmpty ||
        tokenType is! String ||
        tokenType.toLowerCase() != 'bearer') {
      throw ApiException.unexpectedResponse();
    }

    return LoginResponse(
      accessToken: accessToken.trim(),
      tokenType: tokenType,
    );
  }
}
