import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String role; // 'customer', 'technician', 'electrician', 'engineer', or 'admin'
  final String? phoneNumber;
  final String? avatarUrl;

  UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.phoneNumber,
    this.avatarUrl,
  });
}

class AuthService {
  SupabaseClient get _supabase => Supabase.instance.client;

  Stream<UserProfile?> get onAuthStateChanged {
    return _supabase.auth.onAuthStateChange.map((data) {
      final user = data.session?.user;
      if (user == null) return null;

      return UserProfile(
        uid: user.id,
        email: user.email ?? '',
        displayName: user.userMetadata?['full_name'] ?? 'User',
        role: _resolveRole(user),
        phoneNumber: user.phone ?? '',
        avatarUrl: user.userMetadata?['avatar_url'] as String?,
      );
    });
  }

  String _resolveRole(User user) {
    final email = user.email?.toLowerCase() ?? '';
    if (email.contains('admin')) {
      return 'admin';
    }
    final metaRole = user.userMetadata?['role'] as String?;
    if (metaRole != null && metaRole.trim().isNotEmpty) {
      return metaRole.trim().toLowerCase();
    }
    if (email.contains('tech') || email.contains('electrician')) {
      return 'technician';
    }
    return 'customer';
  }

  UserProfile? get currentUser {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    return UserProfile(
      uid: user.id,
      email: user.email ?? '',
      displayName: user.userMetadata?['full_name'] ?? 'User',
      role: _resolveRole(user),
      phoneNumber: user.phone ?? '',
      avatarUrl: user.userMetadata?['avatar_url'] as String?,
    );
  }

  Future<UserProfile?> signInWithEmailAndPassword(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user == null) return null;

      return UserProfile(
        uid: user.id,
        email: user.email ?? '',
        displayName: user.userMetadata?['full_name'] ?? 'User',
        role: _resolveRole(user),
        phoneNumber: user.phone ?? '',
        avatarUrl: user.userMetadata?['avatar_url'] as String?,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<UserProfile?> registerWithEmailAndPassword(String email, String password, String name, String role) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'role': role,
        },
      );

      final user = response.user;
      if (user == null) return null;

      return UserProfile(
        uid: user.id,
        email: user.email ?? '',
        displayName: name,
        role: role,
        phoneNumber: user.phone ?? '',
        avatarUrl: user.userMetadata?['avatar_url'] as String?,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}
