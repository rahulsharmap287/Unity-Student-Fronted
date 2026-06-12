import 'dart:convert'; // ✅ Naya import for JSON
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http; // ✅ Naya import for API call
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart' show FirebaseMessaging, RemoteMessage;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'Individual Chat/Individual_Chat.dart';
import 'LoginPage/LoginPage.dart';
import 'HomeScreen/HomeScreenPage.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
String? globalSavedToken;

// ✅ Android Sound Channel Setup
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', // id
  'High Importance Notifications', // title
  description: 'This channel is used for important notifications.',
  importance: Importance.high,
  playSound: true,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

// ✅ 1. Token bhejne wala naya function (Aapki help ke liye add kiya)
Future<void> sendTokenToServer(String username, String fcmToken) async {
  try {
    final response = await http.post(
      Uri.parse("https://unity-student.onrender.com/update-fcm-token"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "username": username,
        "fcmToken": fcmToken,
      }),
    );
    if (response.statusCode == 200) {
      print("✅ DB: FCM Token Updated Successfully");
    } else {
      print("❌ DB Update Fail: ${response.body}");
    }
  } catch (e) {
    print("❌ API Error: $e");
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Firebase Start Karein
  await Firebase.initializeApp();

  // ✅ Initialize Notification Channel for Sound
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  SharedPreferences prefs = await SharedPreferences.getInstance();
  globalSavedToken = prefs.getString('token');
  String? myUsername = prefs.getString('my_username'); // ✅ Username nikala

  // ✅ Notification Click Listener (App Terminated State)
  FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
    if (message != null) {
      _handleNotificationClick(message);
    }
  });

  // ✅ Notification Click Listener (App Background State)
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    _handleNotificationClick(message);
  });

  // ✅ FCM Token Fetch aur Backend par Send
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  // Android 13+ ke liye permission request (Zaroori hai)
  await messaging.requestPermission(alert: true, badge: true, sound: true);

  String? fcmToken = await messaging.getToken();
  print("🔥 TERA FCM TOKEN: $fcmToken");

  // ✅ FIX: Agar token aur username dono hain, toh backend ko bhejo
  // ✅ YE SECTION ZAROORI HAI
  if (fcmToken != null && myUsername != null) {
    print("🚀 Sending Token to server for user: $myUsername");
    sendTokenToServer(myUsername, fcmToken); // Ye function aapne pehle hi likha hua hai
  }

  // Foreground Notification Setup (Taaki app khuli ho tab bhi sound aaye)
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );

  runApp(MyApp(token: globalSavedToken));
}

// ... Baaki _handleNotificationClick aur MyApp same rahega ...
void _handleNotificationClick(RemoteMessage message) {
  if (message.data['type'] == 'chat') {
    String sender = message.data['sender'];
    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (context) => IndividualChatPage(
        userName: sender,
        profilePic: "",
        token: globalSavedToken,
      )),
    );
  }
}

class MyApp extends StatelessWidget {
  final String? token;
  const MyApp({super.key, this.token});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Unity Student',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7B2FF7)),
        useMaterial3: true,
      ),
      home: (token != null && token!.isNotEmpty)
          ? HomeScreen(token: token!)
          : const LogInPage(),
      routes: {
        '/login': (context) => const LogInPage(),
      },
    );
  }
}