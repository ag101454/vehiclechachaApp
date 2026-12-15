import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // <-- CRITICAL IMPORT ADDED HERE

import '../models/guide.dart';
import '../models/wallpaper.dart';
import '../models/chat.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'https://vehiclechacha.vercel.app/api';
  static const _tokenKey = 'vc_admin_token';

  final http.Client _client;
  final FlutterSecureStorage _storage;

  ApiService({http.Client? client, FlutterSecureStorage? storage})
      : _client = client ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage();

  // ── Token ─────────────────────────────────────────────────────────
  Future<void> saveToken(String t) => _storage.write(key: _tokenKey, value: t);
  Future<String?> getToken() => _storage.read(key: _tokenKey);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
  Future<bool> hasToken() async => (await getToken())?.isNotEmpty ?? false;

  Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (auth) {
      final t = await getToken();
      if (t != null) h['Authorization'] = 'Bearer $t';
    }
    return h;
  }

  // ── Core request (Used for remaining Vercel API features) ──
  Future<dynamic> _request(
      String method,
      String path, {
        Map<String, dynamic>? body,
        Map<String, String>? query,
        bool auth = false,
        Duration timeout = const Duration(seconds: 20),
      }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = await _headers(auth: auth);

    try {
      late http.Response res;
      switch (method) {
        case 'GET':
          res = await _client.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          res = await _client.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(timeout);
        case 'PUT':
          res = await _client.put(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(timeout);
        case 'PATCH':
          res = await _client.patch(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(timeout);
        case 'DELETE':
          res = await _client.delete(uri, headers: headers).timeout(timeout);
        default:
          throw ApiException(0, 'Unsupported method $method');
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (res.body.isEmpty) return null;
        return jsonDecode(res.body);
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        await clearToken();
        throw ApiException(res.statusCode, 'Session expired. Please log in again.');
      }
      throw ApiException(res.statusCode, _extract(res.body) ?? 'Request failed');
    } on ApiException {
      rethrow;
    } catch (e) {
      debugPrint('[Api] $method $path → $e');
      throw ApiException(0, 'Chacha ko internet nahi mil raha');
    }
  }

  String? _extract(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map) return j['message']?.toString() ?? j['error']?.toString();
    } catch (_) {}
    return null;
  }

  List<dynamic> _list(dynamic v) {
    if (v is List) return v;
    if (v is Map && v['data'] is List) return v['data'] as List;
    if (v is Map && v['items'] is List) return v['items'] as List;
    return const [];
  }

  Map<String, dynamic> _map(dynamic v) {
    if (v is Map<String, dynamic>) return v;
    if (v is Map) return Map<String, dynamic>.from(v);
    return const {};
  }

  // ── Live Fuel Prices (fuel.trackmate.page API) ────────────────────
  Future<List<dynamic>> getLiveFuelPrices() async {
    try {
      final response = await http.get(
        Uri.parse('https://fuel.trackmate.page/api/prices'),
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'VehicleChacha-App',
        },
      ).timeout(const Duration(seconds: 10));

      debugPrint("FUEL_API_RAW: ${response.body}");

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        if (decoded is List) {
          Map<String, dynamic>? petrolEntry;
          Map<String, dynamic>? dieselEntry;

          for (var item in decoded) {
            if (item is! Map) continue;
            final product = item['product']?.toString().toLowerCase() ?? '';

            if (product == 'petrol' || product == 'ms') {
              petrolEntry = Map<String, dynamic>.from(item);
            }
            if (product == 'hsd' || product == 'diesel') {
              dieselEntry = Map<String, dynamic>.from(item);
            }
          }

          final List<Map<String, dynamic>> formattedPrices = [];

          if (petrolEntry != null) {
            formattedPrices.add({
              'name': 'Petrol',
              'price': petrolEntry['price'] ?? 0,
              'change': null,
            });
          }
          if (dieselEntry != null) {
            formattedPrices.add({
              'name': 'Diesel',
              'price': dieselEntry['price'] ?? 0,
              'change': null,
            });
          }

          if (formattedPrices.isNotEmpty) {
            return formattedPrices;
          }
        }
      }
      return await _getFallbackFuelPrices();
    } catch (e) {
      debugPrint("Live Fuel API Error: $e");
      return await _getFallbackFuelPrices();
    }
  }

  Future<List<dynamic>> _getFallbackFuelPrices() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('fuel_prices').get();
      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
      }
    } catch (e) {
      debugPrint("Firestore Fuel Fallback Error: $e");
    }

    return [
      {'name': 'Petrol', 'price': 312.00, 'change': null},
      {'name': 'Diesel', 'price': 346.00, 'change': null},
    ];
  }

  // ── Dynamic Brands (Generated from Vehicles) ──────────────────────
  Future<List<dynamic>> getDynamicBrands() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('vehicles').get();

      final Set<String> uniqueBrands = {};
      final List<Map<String, dynamic>> brandList = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final brand = data['brand']?.toString().trim();

        if (brand != null && brand.isNotEmpty && !uniqueBrands.contains(brand)) {
          uniqueBrands.add(brand);
          brandList.add({
            'name': brand,
            'logoUrl': data['imageUrl'] ?? '',
          });
        }
      }

      brandList.sort((a, b) => a['name'].compareTo(b['name']));
      return brandList;
    } catch (e) {
      debugPrint("Firestore Dynamic Brands Error: $e");
      return [];
    }
  }

  // ── Mashwara (Firestore) ──────────────────────────────────────────
  Future<void> submitMashwara({
    required String name,
    required String phone,
    required String budget,
    required String message,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('mashwara_requests').add({
        'name': name,
        'phone': phone,
        'budget': budget,
        'message': message,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Submit Mashwara Error: $e");
      throw ApiException(0, 'Failed to submit request. Please try again.');
    }
  }

  Future<List<dynamic>> getMashwaraRequests() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('mashwara_requests')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint("Fetch Mashwara Error: $e");
      return [];
    }
  }

  Future<void> deleteMashwaraRequest(String id) async {
    await FirebaseFirestore.instance.collection('mashwara_requests').doc(id).delete();
  }

  // ── Group Chats (Firestore) ───────────────────────────────────────
  Future<List<ChatRoom>> getChatRoomsList() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('vehicles').get();
      final Set<String> uniqueModels = {};
      final List<ChatRoom> rooms = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final modelName = (data['name'] ?? data['model'] ?? 'Unknown Car').toString();

        if (!uniqueModels.contains(modelName)) {
          uniqueModels.add(modelName);
          rooms.add(ChatRoom(
            id: modelName,
            name: '$modelName Owners',
            imageUrl: data['imageUrl'],
            memberCount: 0,
          ));
        }
      }
      return rooms;
    } catch (e) {
      debugPrint("Firestore ChatRooms Error: $e");
      return [];
    }
  }

  Future<List<ChatMessage>> getChatMessagesList(String roomId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(roomId)
          .collection('messages')
          .orderBy('createdAt', descending: false)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return ChatMessage.fromJson(data);
      }).toList();
    } catch (e) {
      debugPrint("Firestore ChatMessages Error: $e");
      return [];
    }
  }

  Future<void> sendChatMessage({
    required String roomId,
    required String text,
    required String senderName,
    String? imageUrl,
    bool isAdmin = false,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(roomId)
          .collection('messages')
          .add({
        'text': text,
        'senderName': senderName,
        'isAdmin': isAdmin,
        'createdAt': FieldValue.serverTimestamp(),
        'imageUrl': imageUrl,
        'isPinned': false,
      });
    } catch (e) {
      debugPrint("Firestore SendMessage Error: $e");
      throw ApiException(0, 'Failed to send message.');
    }
  }

  Future<void> pinChatMessage(String roomId, String messageId, bool pinned) async {
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({'isPinned': pinned});
  }

  Future<void> deleteChatMessage(String roomId, String messageId) async {
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  // ── Wallpapers (Firestore) ────────────────────────────────────────
  Future<List<dynamic>> getWallpapers({String? device}) async {
    try {
      Query query = FirebaseFirestore.instance.collection('wallpapers');

      if (device != null && device.isNotEmpty) {
        query = query.where('deviceType', isEqualTo: device);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint("Firestore Wallpapers Error: $e");
      return [];
    }
  }

  Future<List<Wallpaper>> getWallpapersList({String? device}) async {
    final list = await getWallpapers(device: device);
    return list.whereType<Map<String, dynamic>>().map((json) => Wallpaper.fromJson(json)).toList();
  }

  Future<void> createWallpaper(Map<String, dynamic> payload) async {
    await FirebaseFirestore.instance.collection('wallpapers').add({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteWallpaper(String id) async {
    await FirebaseFirestore.instance.collection('wallpapers').doc(id).delete();
  }

  // ── Guides (Firestore) ────────────────────────────────────────────
  Future<List<dynamic>> getGuides({String? category}) async {
    try {
      Query query = FirebaseFirestore.instance.collection('guides').orderBy('createdAt', descending: true);

      if (category != null && category.isNotEmpty) {
        query = query.where('category', isEqualTo: category);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint("Firestore Guides Error: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>> getGuideBySlug(String slug) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('guides')
          .where('slug', isEqualTo: slug)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return {};

      final doc = snapshot.docs.first;
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    } catch (e) {
      debugPrint("Firestore Guide Error: $e");
      return {};
    }
  }

  Future<void> trackGuideView(String id) async {
    try {
      await FirebaseFirestore.instance.collection('guides').doc(id).update({
        'views': FieldValue.increment(1)
      });
    } catch (e) {
      debugPrint("Failed to track view: $e");
    }
  }

  Future<List<Guide>> getGuidesList({String? category}) async {
    final list = await getGuides(category: category);
    return list.whereType<Map<String, dynamic>>().map((json) => Guide.fromJson(json)).toList();
  }

  Future<Guide> getGuideDetails(String slug) async {
    final json = await getGuideBySlug(slug);
    return Guide.fromJson(json);
  }

  Future<Map<String, dynamic>> createGuide(Map<String, dynamic> payload) async {
    final data = {
      ...payload,
      'views': 0,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final docRef = await FirebaseFirestore.instance.collection('guides').add(data);
    return {'id': docRef.id, ...data};
  }

  Future<Map<String, dynamic>> updateGuide(String id, Map<String, dynamic> payload) async {
    await FirebaseFirestore.instance.collection('guides').doc(id).update(payload);
    return {'id': id, ...payload};
  }

  Future<void> deleteGuide(String id) async {
    await FirebaseFirestore.instance.collection('guides').doc(id).delete();
  }

  // ── Vehicles (Firestore) ──────────────────────────────────────────
  Future<List<dynamic>> getVehicles({bool? isPopular, String? brand}) async {
    try {
      Query query = FirebaseFirestore.instance.collection('vehicles');

      if (isPopular == true) {
        query = query.where('isPopular', isEqualTo: true);
      }
      if (brand != null && brand.isNotEmpty) {
        query = query.where('brand', isEqualTo: brand);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint("Firestore Vehicles Error: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>> getVehicle(String id) async {
    final doc = await FirebaseFirestore.instance.collection('vehicles').doc(id).get();
    if (!doc.exists) return {};
    final data = doc.data() as Map<String, dynamic>;
    data['id'] = doc.id;
    return data;
  }

  Future<void> deleteVehicle(String id) async {
    await FirebaseFirestore.instance.collection('vehicles').doc(id).delete();
  }

  Future<Map<String, dynamic>> createVehicle(Map<String, dynamic> p) async {
    final docRef = await FirebaseFirestore.instance.collection('vehicles').add(p);
    return {'id': docRef.id, ...p};
  }

  Future<Map<String, dynamic>> updateVehicle(String id, Map<String, dynamic> p) async {
    await FirebaseFirestore.instance.collection('vehicles').doc(id).update(p);
    return {'id': id, ...p};
  }

  // ── Advanced Search (Find My Car) ─────────────────────────────────
  Future<List<dynamic>> searchVehicles({
    int? minPrice,
    int? maxPrice,
    String? bodyType,
    String? transmission,
    String? brand,
  }) async {
    try {
      Query query = FirebaseFirestore.instance.collection('vehicles');

      if (bodyType != null && bodyType.isNotEmpty && bodyType != 'Any') {
        query = query.where('bodyType', isEqualTo: bodyType);
      }

      if (transmission != null && transmission.isNotEmpty && transmission != 'Any') {
        query = query.where('transmission', isEqualTo: transmission);
      }

      if (brand != null && brand.isNotEmpty && brand != 'Any') {
        query = query.where('brand', isEqualTo: brand);
      }

      final snapshot = await query.get();

      List<dynamic> results = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      if (minPrice != null && maxPrice != null) {
        results = results.where((car) {
          final price = (car['price'] is num) ? car['price'] as num : 0;
          return price >= minPrice && price <= maxPrice;
        }).toList();
      }

      return results;
    } catch (e) {
      debugPrint("Advanced Search Error: $e");
      return [];
    }
  }

  // ── Reviews (Firestore) ───────────────────────────────────────────
  Future<void> submitReview({
    required String carId,
    required String userName,
    required int rating,
    required String text,
  }) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid; // <-- ADDED

      await FirebaseFirestore.instance
          .collection('vehicles')
          .doc(carId)
          .collection('reviews')
          .add({
        'userId': userId, // <-- ADDED
        'userName': userName,
        'rating': rating,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Submit Review Error: $e");
      throw ApiException(0, 'Failed to submit review.');
    }
  }

  Future<List<dynamic>> getCarReviews(String carId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('vehicles')
          .doc(carId)
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint("Fetch Reviews Error: $e");
      return [];
    }
  }

  Future<List<dynamic>> getAllReviews() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collectionGroup('reviews')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        final pathSegments = doc.reference.path.split('/');
        if (pathSegments.length >= 2) {
          data['carId'] = pathSegments[1];
        }
        return data;
      }).toList();
    } catch (e) {
      debugPrint("Fetch All Reviews Error: $e");
      return [];
    }
  }

  Future<void> deleteReview(String carId, String reviewId) async {
    await FirebaseFirestore.instance
        .collection('vehicles')
        .doc(carId)
        .collection('reviews')
        .doc(reviewId)
        .delete();
  }

  // ── Admin Stats ───────────────────────────────────────────────────
  Stream<Map<String, dynamic>> getAdminStatsStream() {
    return FirebaseFirestore.instance.collection('vehicles').snapshots().asyncMap((vSnapshot) async {
      final rSnapshot = await FirebaseFirestore.instance.collectionGroup('reviews').get();
      final gSnapshot = await FirebaseFirestore.instance.collection('guides').get();

      return {
        'totalVehicles': vSnapshot.size,
        'totalReviews': rSnapshot.size,
        'totalGuides': gSnapshot.size,
        'totalChats': 0,
      };
    });
  }

  // ── Cloudinary Image Upload ───────────────────────────────────────
  Future<String> uploadImage(List<int> bytes, String filename) async {
    const String cloudName = 'uywpv0be';
    const String uploadPreset = 'vehiclechacha_uploads';

    if (bytes.isEmpty) {
      throw ApiException(0, 'The selected image is empty.');
    }

    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = uploadPreset;

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        Uint8List.fromList(bytes),
        filename: filename,
      ));

      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final responseData = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200) {
        final json = jsonDecode(responseData);
        return json['secure_url'];
      } else {
        debugPrint('CLOUDINARY REAL ERROR: $responseData');
        throw ApiException(streamedResponse.statusCode, 'Image upload failed.');
      }
    } on TimeoutException {
      throw ApiException(0, 'Upload timed out.');
    } catch (e) {
      debugPrint("Cloudinary Upload Exception: $e");
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Failed to upload image: $e');
    }
  }
}