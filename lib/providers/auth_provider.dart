import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../services/api_service.dart';

enum UserRole { guest, admin }

class AuthProvider extends ChangeNotifier {
  final ApiService _api;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  UserRole _role = UserRole.guest;
  String? _name;
  bool _loading = false;
  bool _bootstrapped = false;

  AuthProvider(this._api);

  UserRole get role => _role;
  bool get isAdmin => _role == UserRole.admin;
  bool get loading => _loading;
  bool get bootstrapped => _bootstrapped;
  String? get name => _name;

  Future<void> bootstrap() async {
    // SECURITY FIX: Force Guest mode on app startup.
    // We do not auto-login the admin even if Firebase has a saved session.
    _role = UserRole.guest;
    _name = null;

    // Clear the saved token so no API requests are sent as Admin
    await _api.clearToken();

    // Also ensure we are signed out of Firebase so the session is completely fresh
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint("Error signing out on boot: $e");
    }

    // Subscribe to Push Notifications (For all users)
    try {
      await FirebaseMessaging.instance.subscribeToTopic('all_users');
      debugPrint('Subscribed to all_users topic');
    } catch (e) {
      debugPrint('Failed to subscribe to topic: $e');
    }

    _bootstrapped = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _loading = true;
    notifyListeners();

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final token = await credential.user?.getIdToken();
      if (token != null) {
        await _api.saveToken(token);
      }

      _role = UserRole.admin;
      _name = credential.user?.displayName ?? 'Admin';
    } catch (e) {
      debugPrint('Firebase Login Failed: $e');
      rethrow;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    await _api.clearToken();
    _role = UserRole.guest;
    _name = null;
    notifyListeners();
  }
}