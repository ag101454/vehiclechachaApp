import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart' show FlutterQuillLocalizations;
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'providers/auth_provider.dart';
import 'providers/user_provider.dart';
import 'services/api_service.dart';
import 'screens/root_shell.dart';
import 'theme/app_theme.dart';

const AndroidNotificationChannel _channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.max,
);

final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  String? token = await FirebaseMessaging.instance.getToken();
  debugPrint("FCM_TEST_TOKEN: $token");

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initializationSettingsIOS = DarwinInitializationSettings();

  await _localNotifications.initialize(
    settings: const InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    ),
    onDidReceiveNotificationResponse: (NotificationResponse response) {},
  );

  await _localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_channel);

  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(alert: true, badge: true, sound: true);

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    final notification = message.notification;
    if (notification != null) {
      _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    }
  });

  runApp(const VehicleChachaApp());
}

class VehicleChachaApp extends StatelessWidget {
  const VehicleChachaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiService>(create: (_) => ApiService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (ctx) => AuthProvider(ctx.read<ApiService>())..bootstrap(),
        ),
        ChangeNotifierProvider<UserProvider>(
          create: (_) => UserProvider()..loadUser(),
        ),
      ],
      child: MaterialApp(
        title: 'VehicleChacha',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,

        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FlutterQuillLocalizations.delegate,
        ],
        supportedLocales: FlutterQuillLocalizations.supportedLocales,

        home: const AnimatedSplashScreen(nextScreen: RootShell()),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  CREATIVE TYPOGRAPHY SPLASH (NO LOGO - TEXT ONLY)
// ─────────────────────────────────────────────────────────────
class AnimatedSplashScreen extends StatefulWidget {
  final Widget nextScreen;
  const AnimatedSplashScreen({super.key, required this.nextScreen});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _letterController;
  late AnimationController _underlineController;
  late AnimationController _taglineController;

  static const String _word1 = 'Vehicle';
  static const String _word2 = 'Chacha';
  static const int _totalLetters = 12;

  static const Color _colorWhite = Colors.white;
  static const Color _colorYellow = Color(0xFFFFC107);

  @override
  void initState() {
    super.initState();

    _letterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _underlineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _taglineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _runSequence();
  }

  Future<void> _runSequence() async {
    await _letterController.forward();
    await _underlineController.forward();
    await _taglineController.forward();

    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, __, ___) => widget.nextScreen,
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    _letterController.dispose();
    _underlineController.dispose();
    _taglineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildWord(_word1, 0, _colorWhite),
                _buildWord(_word2, _word1.length, _colorYellow),
              ],
            ),

            const SizedBox(height: 12),

            AnimatedBuilder(
              animation: _underlineController,
              builder: (_, __) {
                return Container(
                  height: 3,
                  width: 220 * _underlineController.value,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: const LinearGradient(
                      colors: [_colorWhite, _colorYellow],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            FadeTransition(
              opacity: CurvedAnimation(
                parent: _taglineController,
                curve: Curves.easeOut,
              ),
              child: const Text(
                "PAKISTAN'S AUTOMOTIVE PLATFORM",
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWord(String word, int startIndex, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(word.length, (i) {
        final globalIndex = startIndex + i;

        final start = globalIndex / _totalLetters * 0.7;
        final end = math.min(start + 0.35, 1.0);

        final curved = CurvedAnimation(
          parent: _letterController,
          curve: Interval(
            start.clamp(0.0, 1.0),
            end.clamp(0.0, 1.0),
            curve: Curves.easeOutBack,
          ),
        );

        return AnimatedBuilder(
          animation: curved,
          builder: (_, __) {
            final t = curved.value;
            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 30),
                child: Transform.scale(
                  scale: 0.6 + t * 0.4,
                  child: Text(
                    word[i],
                    style: TextStyle(
                      color: color,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -1.5,
                      height: 1,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}