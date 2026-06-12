import 'dart:convert' show jsonDecode, jsonEncode;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'Individual Chat/Individual_Chat.dart';
import 'Modals/chatModel.dart';
import 'contsant.dart';
import '../Services/socket_service.dart';

class ChatListPage extends StatefulWidget {
  final String token;
  const ChatListPage({super.key, required this.token});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  List<ChatUserModel> chatUsers = [];
  String? myUsername;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initSocket();
    _loadCachedChats();
    _loadRealUsers();
  }

  void _initSocket() {
    SocketService().disconnect();
    SocketService().connect(widget.token);

    SocketService().messages.listen((rawData) {
      if (!mounted) return;
      final data = jsonDecode(rawData);

      if (data['type'] == 'new_chat' || data['type'] == 'chat_message') {
        _loadRealUsers();
      }
    });
  }

  Future<void> _loadCachedChats() async {
    final prefs = await SharedPreferences.getInstance();
    String? local = prefs.getString('chat_list_cache');
    if (local != null) {
      final List rawData = jsonDecode(local);
      setState(() {
        chatUsers = rawData.map<ChatUserModel>((data) {
          return ChatUserModel(
            name: data['username'] ?? "Unknown",
            profilePic: data['profilePic'] ?? "",
            status: RequestStatus.accepted,
            lastMessage: data['lastMessage'] ?? "No messages yet",
            lastMessageTime: DateTime.parse(data['time'] ?? DateTime.now().toIso8601String()),
            hasNewMessage: (data['unreadCount'] ?? 0) > 0,
            isMuted: data['isMuted'] ?? false,
          );
        }).toList();
        isLoading = false;
      });
    }
  }

  Future<void> _loadRealUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      myUsername = prefs.getString('my_username');
      if (myUsername == null) return;

      final response = await http.get(
        Uri.parse("$baseUrl/get-accepted-friends?username=$myUsername"),
      );

      if (response.statusCode == 200) {
        final List rawData = jsonDecode(response.body);
        await prefs.setString('chat_list_cache', jsonEncode(rawData));

        setState(() {
          chatUsers = rawData.map<ChatUserModel>((data) {
            return ChatUserModel(
              name: data['username'] ?? "Unknown",
              profilePic: data['profilePic'] ?? "",
              status: RequestStatus.accepted,
              lastMessage: data['lastMessage'] ?? "No messages yet",
              lastMessageTime: DateTime.parse(data['time'] ?? DateTime.now().toIso8601String()),
              hasNewMessage: (data['unreadCount'] ?? 0) > 0,
              isMuted: data['isMuted'] ?? false,
            );
          }).toList();

          chatUsers.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Load error: $e");
    }
  }

  Future<void> _toggleMute(String targetUsername) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/toggle-mute?userId=$myUsername&targetId=$targetUsername"),
      );
      if (response.statusCode == 200) {
        _loadRealUsers();
      }
    } catch (e) {
      debugPrint("Mute error: $e");
    }
  }

  Future<void> _deleteChat(String friendUsername) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/delete-chat?myUsername=$myUsername&friendUsername=$friendUsername"),
      );
      if (response.statusCode == 200) {
        _loadRealUsers();
      }
    } catch (e) {
      debugPrint("Delete error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: chatUsers.isEmpty
          ? const Center(child: Text("No chats yet. Start a conversation!"))
          : ListView.builder(
        itemCount: chatUsers.length,
        itemBuilder: (context, index) {
          final user = chatUsers[index];
          return ListTile(
            leading: getAvatar(user.profilePic),
            title: Row(
              children: [
                Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 5),
                if (user.isMuted)
                  const Icon(Icons.volume_off, size: 14, color: Colors.grey),
              ],
            ),
            subtitle: Text(user.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "${user.lastMessageTime.hour.toString().padLeft(2, '0')}:${user.lastMessageTime.minute.toString().padLeft(2, '0')}",
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
                const SizedBox(height: 5),
                if (user.hasNewMessage)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Color(0xFF7B2FF7), // ✨ Purple Dot
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(width: 4, height: 4),
                  )
                else
                  const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
              ],
            ),
            onLongPress: () => _showChatOptions(user),
            onTap: () async {
              // 1. Local state update taaki dot turant chala jaye
              setState(() {
                chatUsers[index].hasNewMessage = false;
              });

              // 2. Chat kholo
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => IndividualChatPage(
                    userName: user.name,
                    token: widget.token,
                    profilePic: user.profilePic,
                  ),
                ),
              );

              // 3. Wapas aane par sync karein
              _loadRealUsers();
            },
          );
        },
      ),
    );
  }

  void _showChatOptions(ChatUserModel user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: Row(
                children: [
                  getAvatar(user.profilePic, radius: 20),
                  const SizedBox(width: 10),
                  Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(user.isMuted ? Icons.volume_up : Icons.volume_off, color: Colors.blue),
              title: Text(user.isMuted ? "Unmute Chat" : "Mute Chat"),
              onTap: () {
                Navigator.pop(context);
                _toggleMute(user.name);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text("Delete Chat", style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteChat(user.name);
              },
            ),
          ],
        ),
      ),
    );
  }
}