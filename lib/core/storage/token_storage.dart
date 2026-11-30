import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorage {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<void> deleteToken();
}

class TokenStorageException implements Exception {
  const TokenStorageException();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'gps_tracker_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    try {
      return await _storage.read(key: _tokenKey);
    } on PlatformException {
      throw const TokenStorageException();
    } on MissingPluginException {
      throw const TokenStorageException();
    }
  }

  @override
  Future<void> writeToken(String token) async {
    if (token.trim().isEmpty) {
      throw const TokenStorageException();
    }

    try {
      await _storage.write(key: _tokenKey, value: token);
    } on PlatformException {
      throw const TokenStorageException();
    } on MissingPluginException {
      throw const TokenStorageException();
    }
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _storage.delete(key: _tokenKey);
    } on PlatformException {
      throw const TokenStorageException();
    } on MissingPluginException {
      throw const TokenStorageException();
    }
  }
}
