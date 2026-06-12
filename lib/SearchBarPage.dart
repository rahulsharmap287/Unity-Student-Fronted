
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity_student/Other_profile_page.dart' show OthersProfilePage;
import 'contsant.dart';
import 'Modals/chatModel.dart' show getAvatar;

class SearchBarPage extends StatefulWidget {
  final String token;
  const SearchBarPage({super.key, required this.token});

  @override
  State<SearchBarPage> createState() => _SearchBarPageState();
}

class _SearchBarPageState extends State<SearchBarPage> {
  List filteredUsers = [];
  List allUsersCache = []; // 👈 Puri list cache ke liye
  bool isLoading = false;
  String? myUsername;

  @override
  void initState() {
    super.initState();
    _loadMyUsername();
    _loadCachedSearch(); // 👈 Local storage check karein
  }

  Future<void> _loadMyUsername() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      myUsername = prefs.getString('my_username');
    });
  }

  // 💾 Cache load karne ka logic
  Future<void> _loadCachedSearch() async {
    final prefs = await SharedPreferences.getInstance();
    String? local = prefs.getString('search_cache');
    if (local != null) {
      setState(() {
        allUsersCache = jsonDecode(local);
      });
    }
  }

  Future<void> _filterSearch(String query) async {
    if (query.isEmpty) {
      setState(() => filteredUsers = []);
      return;
    }

    // 🕵️ Step 1: Pehle local cache mein filter karein (Zero Lag)
    final localResults = allUsersCache.where((u) {
      final name = u['fullName'].toString().toLowerCase();
      final uname = u['username'].toString().toLowerCase();
      return name.contains(query.toLowerCase()) || uname.contains(query.toLowerCase());
    }).toList();

    if (localResults.isNotEmpty) {
      setState(() => filteredUsers = localResults);
    }

    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse("$baseUrl/search-users?q=$query"));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        final freshData = data.where((user) => user['username'] != myUsername).toList();

        setState(() {
          filteredUsers = freshData;
        });

        // ✨ Step 2: Naya data local mein update karein
        final prefs = await SharedPreferences.getInstance();
        prefs.setString('search_cache', jsonEncode(freshData));
        allUsersCache = freshData;
      }
    } catch (e) {
      debugPrint("Search Error: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Search Students"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
              onChanged: _filterSearch,
              decoration: InputDecoration(
                hintText: "Search students by name or username...",
                prefixIcon: const Icon(Icons.search, color: Color(0xFF7B2FF7)),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          if (isLoading) const LinearProgressIndicator(color: Color(0xFF7B2FF7)),
          Expanded(
            child: filteredUsers.isEmpty && !isLoading
                ? _buildEmptyState()
                : ListView.builder(
              itemCount: filteredUsers.length,
              itemBuilder: (context, index) {
                final user = filteredUsers[index];
                return _buildUserTile(user);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserTile(Map<String, dynamic> user) {
    final String username = user['username'];

    return ListTile(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(
            builder: (context) => OthersProfilePage(
              otherUserData: user,
              userThoughts: user['thoughts'] ?? [],
              token: widget.token,
            )
        ));
      },
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      leading: getAvatar(user['profilePic'], radius: 28),
      title: Text(user['fullName'] ?? "No Name", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      subtitle: Text("@$username", style: TextStyle(color: Colors.grey.shade600)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search_rounded, size: 80, color: Colors.grey.shade200),
          const SizedBox(height: 10),
          const Text("Search for your friends", style: TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }
}