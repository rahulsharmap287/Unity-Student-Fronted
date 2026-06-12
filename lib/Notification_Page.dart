
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'Modals/chatModel.dart' show getAvatar;
import 'contsant.dart';
import 'Individual Chat/Individual_Chat.dart';

class NotificationPage extends StatefulWidget {
  final String token;
  const NotificationPage({super.key, required this.token});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List usersList = [];
  bool isLoading = true;
  String? myUsername;

  @override
  void initState() {
    super.initState();
    _loadAndSyncStudents(); // 👈 Smart Sync logic
  }

  Future<void> _loadAndSyncStudents() async {
    final prefs = await SharedPreferences.getInstance();
    myUsername = prefs.getString('my_username');

    // 📥 1. Pehle local storage se load karo
    String? cached = prefs.getString('notifications_cache');
    if (cached != null) {
      setState(() {
        usersList = jsonDecode(cached);
        isLoading = false; // Local data mil gaya, toh spinner hata do
      });
    }

    // 🌐 2. Background mein server se sync karo
    try {
      final response = await http.get(Uri.parse("$baseUrl/new-users"));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        final freshUsers = data.where((user) => user['username'] != myUsername).toList();

        setState(() {
          usersList = freshUsers;
          isLoading = false;
        });

        // 💾 3. Naya data local mein save karo (Overwrite purana cache)
        prefs.setString('notifications_cache', jsonEncode(freshUsers));
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && usersList.isEmpty) return const Center(child: CircularProgressIndicator(color: Color(0xFF7B2FF7)));

    return ListView.builder(
      itemCount: usersList.length,
      itemBuilder: (context, index) {
        final user = usersList[index];
        final String username = user['username'] ?? "Unknown";

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 1),
          color: const Color(0xFF7B2FF7).withOpacity(0.03),
          child: ListTile(
            leading: getAvatar(user['profilePic']),
            title: Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text("Tap to message directly", style: TextStyle(fontSize: 12)),
            trailing: IconButton(
              icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF7B2FF7)),
              onPressed: () async {
                await _startDirectChat(username);
                if (mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => IndividualChatPage(
                        userName: username,
                        profilePic: user['profilePic'] ?? "",
                        token: widget.token,
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _startDirectChat(String targetUser) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? currentMyUsername = prefs.getString('my_username');
      if (currentMyUsername == null) return;

      await http.post(
        Uri.parse("$baseUrl/send-request"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "sender": currentMyUsername,
          "receiver": targetUser,
        }),
      );
    } catch (e) {
      debugPrint("Start chat error: $e");
    }
  }
}