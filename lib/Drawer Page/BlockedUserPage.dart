import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../contsant.dart';

class BlockedUsersPage extends StatefulWidget {
  const BlockedUsersPage({super.key});

  @override
  State<BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends State<BlockedUsersPage> {
  List blockedList = [];
  bool isLoading = true;
  String? myUsername;

  @override
  void initState() {
    super.initState();
    _loadBlockedUsers();
  }

  Future<void> _loadBlockedUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      myUsername = prefs.getString('my_username');

      final response = await http.get(Uri.parse("$baseUrl/get-my-profile?username=$myUsername"))
          .timeout(const Duration(seconds: 5)); // Timeout add kiya

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          blockedList = data['blockedUsers'] ?? [];
          isLoading = false;
        });
      } else {
        // Agar error aaye toh loading band karo
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading blocked users: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _unblockUser(String targetUser) async {
    final response = await http.post(
      Uri.parse("$baseUrl/unblock-user"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "myUsername": myUsername,
        "targetUser": targetUser,
      }),
    );

    if (response.statusCode == 200) {
      setState(() {
        blockedList.remove(targetUser); // 👈 List se turant hatao
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$targetUser Unblocked")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Blocked Users")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : blockedList.isEmpty
          ? const Center(child: Text("No blocked users"))
          : ListView.builder(
        itemCount: blockedList.length,
        itemBuilder: (context, index) {
          final user = blockedList[index];
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(user),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () => _unblockUser(user),
              child: const Text("Unblock", style: TextStyle(color: Colors.white)),
            ),
          );
        },
      ),
    );
  }
}