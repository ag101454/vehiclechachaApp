import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProvider extends ChangeNotifier {
  String? _displayName;
  String? _city;
  String? _uid;
  int _points = 0;
  int _reviewCount = 0;
  bool _isLoaded = false;
  bool _hasSeenChatPrompt = false;

  String? get displayName => _displayName;
  String? get city => _city;
  String? get uid => _uid;
  int get points => _points;
  int get reviewCount => _reviewCount;
  bool get isLoaded => _isLoaded;
  bool get hasName => _displayName != null && _displayName!.isNotEmpty;
  bool get isLoggedIn => _uid != null;
  bool get hasSeenChatPrompt => _hasSeenChatPrompt;

  Future<void> loadUser() async {
    final authUser = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();

    _hasSeenChatPrompt = prefs.getBool('has_seen_chat_prompt') ?? false;

    if (authUser != null) {
      _uid = authUser.uid;

      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(_uid).get();

        if (doc.exists) {
          _displayName = doc.data()?['name'] ?? authUser.displayName ?? 'User';
          _city = doc.data()?['city'] ?? prefs.getString('user_city');
          _points = doc.data()?['points'] ?? 0;
        } else {
          _displayName = authUser.displayName ?? 'User';
          _city = prefs.getString('user_city');
          _points = 0;
          await FirebaseFirestore.instance.collection('users').doc(_uid).set({
            'name': _displayName,
            'email': authUser.email,
            'points': 0,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        // Fetch review count (Bypassing Firestore index bug)
        final reviewsSnapshot = await FirebaseFirestore.instance
            .collectionGroup('reviews')
            .get();
        _reviewCount = reviewsSnapshot.docs
            .where((doc) => doc.data()['userId'] == _uid)
            .length;

      } catch (e) {
        debugPrint("Error loading user profile: $e");
      }
    } else {
      // Guest mode
      _displayName = prefs.getString('user_display_name');
      _city = prefs.getString('user_city');
    }

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async {
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      _uid = credential.user!.uid;
      _displayName = name;
      _points = 0;
      _reviewCount = 0;
      _hasSeenChatPrompt = false; // Reset for new user

      await FirebaseFirestore.instance.collection('users').doc(_uid).set({
        'name': name,
        'email': email,
        'points': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      notifyListeners();
    } catch (e) {
      debugPrint("Registration Error: $e");
      rethrow;
    }
  }

  Future<void> login(String email, String password) async {
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      _uid = credential.user!.uid;
      final doc = await FirebaseFirestore.instance.collection('users').doc(_uid).get();

      if (doc.exists) {
        _displayName = doc.data()?['name'] ?? 'User';
        _city = doc.data()?['city'];
        _points = doc.data()?['points'] ?? 0;
      } else {
        _displayName = credential.user!.displayName ?? 'User';
        _points = 0;
        await FirebaseFirestore.instance.collection('users').doc(_uid).set({
          'name': _displayName,
          'email': email,
          'points': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      final reviewsSnapshot = await FirebaseFirestore.instance
          .collectionGroup('reviews')
          .get();
      _reviewCount = reviewsSnapshot.docs
          .where((doc) => doc.data()['userId'] == _uid)
          .length;

      notifyListeners();
    } catch (e) {
      debugPrint("Login Error: $e");
      rethrow;
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    _uid = null;
    _displayName = null;
    _city = null;
    _points = 0;
    _reviewCount = 0;
    _hasSeenChatPrompt = false;
    notifyListeners();
  }

  Future<void> addPoints(int amount) async {
    if (_uid == null) return;

    _points += amount;
    _reviewCount += 1;
    notifyListeners();

    try {
      await FirebaseFirestore.instance.collection('users').doc(_uid).set({
        'points': FieldValue.increment(amount),
        'name': _displayName,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error adding points: $e");
    }
  }

  Future<void> setDisplayName(String name, String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_display_name', name);
    await prefs.setString('user_city', city);
    _displayName = name;
    _city = city;

    // If logged in, update Firestore too
    if (_uid != null) {
      await FirebaseFirestore.instance.collection('users').doc(_uid).update({
        'name': name,
        'city': city,
      });
    }

    notifyListeners();
  }

  Future<void> setHasSeenChatPrompt() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_chat_prompt', true);
    _hasSeenChatPrompt = true;
    notifyListeners();
  }
}