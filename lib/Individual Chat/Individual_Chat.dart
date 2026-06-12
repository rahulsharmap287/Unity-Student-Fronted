// reply Logic function
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart' show SharedPreferences;
import 'package:swipe_to/swipe_to.dart'; // 👈 Step 1: Naya import add kiya
import '../Services/socket_service.dart';
import '../contsant.dart';
import '../Modals/chatModel.dart' show getAvatar;

class IndividualChatPage extends StatefulWidget {
  final String userName;
  final String profilePic;
  final String? token;

  const IndividualChatPage({
    super.key,
    required this.userName,
    required this.profilePic,
    this.token,
  });

  @override
  State<IndividualChatPage> createState() => _IndividualChatPageState();
}

class _IndividualChatPageState extends State<IndividualChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SocketService _socketService = SocketService();
  final List<Map<String, dynamic>> _messages = [];
  bool isUserOnline = false;
  bool isBlockedByMe = false;
  String? myUsername;
  Map<String, dynamic>? replyingMessage; // 👈 Step 2: Reply store karne ke liye variable

  void _scrollToBottom({bool isNewMessage = true}) {
    if (_scrollController.hasClients) {
      if (isNewMessage) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadMyUsernameAndBlockStatus();
    _loadChatHistory().then((_) => _markAsRead());
    // _markAsRead();
    // _loadChatHistory();
    if (widget.token != null) {
      _socketService.connect(widget.token!);
      _socketService.messages.listen((rawData) {
        final data = jsonDecode(rawData.toString());

        if (data['type'] == 'delete_message') {
          if (mounted) {
            setState(() {
              _messages.removeWhere((msg) => msg['id'] == data['messageId']);
            });
          }
          return;
        }

        if (data['type'] == 'status' && data['username'] == widget.userName) {
          if (mounted) setState(() => isUserOnline = data['online']);
        }

        if (data['from'] == widget.userName) {
          if (isBlockedByMe) {
            debugPrint("Message ignored because user is blocked.");
            return;
          }

          if (mounted) {
            setState(() {
              _messages.add({
                "id": data['messageId'],
                "text": data['text'],
                "isMe": false,
                "replyText": data['replyText'], // 👈 Backend se aaya hua reply text save kiya
              });
            });
            Future.delayed(const Duration(milliseconds: 100), () => _scrollToBottom());
          }
        }
      });
    }
  }

  Future<void> _loadMyUsernameAndBlockStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? currentMyUsername = prefs.getString('my_username');
    setState(() { myUsername = currentMyUsername; });
    if (currentMyUsername != null) {
      try {
        final response = await http.get(Uri.parse("$baseUrl/get-my-profile?username=$currentMyUsername"));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          List blockedUsers = data['blockedUsers'] ?? [];
          setState(() { isBlockedByMe = blockedUsers.contains(widget.userName); });
        }
      } catch (e) { debugPrint("Block Status Error: $e"); }
    }
  }

  Future<void> _markAsRead() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? currentMyUsername = prefs.getString('my_username');
      if (currentMyUsername == null) return;
      await http.post(
        Uri.parse("$baseUrl/markasread"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({ "myUsername": currentMyUsername, "friendUsername": widget.userName }),
      );
    } catch (e) { debugPrint("MarkRead Error: $e"); }
  }

  Future<void> _loadChatHistory() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? myUsername = prefs.getString('my_username');
      final response = await http.get(Uri.parse("$baseUrl/get-messages?from=$myUsername&to=${widget.userName}"));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        setState(() {
          _messages.clear();
          for (var msg in data) {
            if (isBlockedByMe && msg['from'] == widget.userName) continue;
            _messages.add({
              "id": msg['id'],
              "text": msg['text'],
              "isMe": msg['from'] == myUsername,
              "replyText": msg['replyText'],
            });
          }
        });
        Future.delayed(const Duration(milliseconds: 300), () => _scrollToBottom(isNewMessage: false));
      }
    } catch (e) { debugPrint("History Load Error: $e"); }
  }

  // void _sendMessage() {
  //   if (_messageController.text.trim().isNotEmpty) {
  //     final String text = _messageController.text.trim();
  //
  //     // 👈 Step 3: SendMessage mein reply details bheji
  //     _socketService.sendMessage(
  //       to: widget.userName,
  //       text: text,
  //       replyToId: replyingMessage?['id'],
  //       replyText: replyingMessage?['text'],
  //     );
  //
  //     setState(() {
  //       _messages.add({
  //         "id": DateTime.now().millisecondsSinceEpoch.toString(),
  //         "text": text,
  //         "isMe": true,
  //         "replyText": replyingMessage?['text'], // 👈 UI mein reply preview dikhane ke liye
  //       });
  //       replyingMessage = null; // Send karne ke baad box hide kar do
  //     });
  //     _messageController.clear();
  //     Future.delayed(const Duration(milliseconds: 100), () => _scrollToBottom());
  //   }
  // }

  void _sendMessage() {
    if (_messageController.text.trim().isNotEmpty && myUsername != null) { // 👈 myUsername check add kiya
      final String text = _messageController.text.trim();

      // 👈 Step 3: SendMessage mein 'from' details bhi bheji jo SocketService expect kar raha hai
      _socketService.sendMessage(
        from: myUsername!, // 👈 YE LINE ZAROORI HAI: Taaki backend ko pata chale sender kaun hai
        to: widget.userName,
        text: text,
        replyToId: replyingMessage?['id'],
        replyText: replyingMessage?['text'],
      );

      setState(() {
        _messages.add({
          "id": DateTime.now().millisecondsSinceEpoch.toString(),
          "text": text,
          "isMe": true,
          "replyText": replyingMessage?['text'],
        });
        replyingMessage = null;
      });
      _messageController.clear();
      Future.delayed(const Duration(milliseconds: 100), () => _scrollToBottom());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        elevation: 1,
        backgroundColor: Colors.white,
        leadingWidth: 70,
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          child: Row(
            children: [
              const SizedBox(width: 5),
              const Icon(Icons.arrow_back, color: Colors.black, size: 24),
              getAvatar(widget.profilePic, radius: 18),
            ],
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.userName, style: const TextStyle(fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold)),
            Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(color: isUserOnline ? Colors.green : Colors.grey, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(isUserOnline ? "Active now" : "Offline", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ],
        ),
        // ✅ Ye wala section button dikhayega
        actions: [
          if (!isBlockedByMe) // Agar block nahi hai tabhi option dikhao
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.black),
              onSelected: (value) {
                if (value == 'block') _showBlockDialog();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block, color: Colors.red, size: 20),
                      SizedBox(width: 10),
                      Text("Block User", style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
              itemCount: _messages.length,
              controller: _scrollController,
              itemBuilder: (context, index) {
                bool isMe = _messages[index]['isMe'];
                // 👈 Step 4: SwipeTo add kiya taaki message swipe ho sake
                return SwipeTo(
                  onRightSwipe: (details) {
                    setState(() {
                      replyingMessage = _messages[index]; // Swipe karte hi reply mode ON
                    });
                  },
                  child: _buildMessageBubble(_messages[index], isMe, index),
                );
              },
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message, bool isMe, int index) {
    String text = message['text'];
    String? replyText = message['replyText']; // 👈 Step 5: Bubble mein reply preview handle kiya

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (replyText != null && replyText.trim().isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 2, left: 10, right: 10),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(replyText, style: TextStyle(fontSize: 12, color: Colors.black54, fontStyle: FontStyle.italic)),
            ),
          GestureDetector(
            onLongPress: () => isMe ? _showDeleteDialog(index) : null,
            child: Container(
              padding:  EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.symmetric(vertical: 5),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFF7B2FF7) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 0),
                  bottomRight: Radius.circular(isMe ? 0 : 16),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
              ),
              child: Text(text, style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  // 👈 Step 6: Reply Preview Box (Keyboard ke upar)
  Widget _buildReplyPreview() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: const Color(0xFF7B2FF7), width: 4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(replyingMessage!['isMe'] ? "You" : widget.userName,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7B2FF7))),
                Text(replyingMessage!['text'], maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => setState(() => replyingMessage = null),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    if (isBlockedByMe) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        color: Colors.red.shade50,
        child: const Center(child: Text("You blocked this user.", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (replyingMessage != null) _buildReplyPreview(), // 👈 Reply box dikhao
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)]),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(30)),
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(hintText: "Type a message...", border: InputBorder.none),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _sendMessage,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Color(0xFF7B2FF7), shape: BoxShape.circle),
                    child: const Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showDeleteDialog(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Message?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              final String? messageId = _messages[index]['id'];
              if (messageId != null) {
                final response = await http.post(
                  Uri.parse("$baseUrl/delete-message"),
                  headers: {"Content-Type": "application/json"},
                  body: jsonEncode({ "messageId": messageId, "to": widget.userName }),
                );
                if (response.statusCode == 200) {
                  setState(() { _messages.removeAt(index); });
                  if (mounted) Navigator.pop(context);
                }
              }
            },
            child: const Text("Delete for Everyone", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
   // _socketService.disconnect();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // void _showBlockDialog() {
  //   if (myUsername == null) return;
  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text("Block User?"),
  //       actions: [
  //         TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
  //         TextButton(
  //           onPressed: () async {
  //             final response = await http.post(Uri.parse("$baseUrl/block-user"), headers: {"Content-Type": "application/json"}, body: jsonEncode({ "myUsername": myUsername, "targetUser": widget.userName }));
  //             if (response.statusCode == 200) { if (mounted) { setState(() { isBlockedByMe = true; }); Navigator.pop(context); } }
  //           },
  //           child: const Text("Block", style: TextStyle(color: Colors.red)),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  void _showBlockDialog() {
    if (myUsername == null) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Block User?"),
        content: const Text("Are you sure you want to block this student? You won't receive messages from them."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey))
          ),
          TextButton(
            onPressed: () async {
              try {
                final response = await http.post(
                    Uri.parse("$baseUrl/block-user"),
                    headers: {"Content-Type": "application/json"},
                    body: jsonEncode({ "myUsername": myUsername, "targetUser": widget.userName })
                );

                if (response.statusCode == 200) {
                  if (mounted) {
                    setState(() { isBlockedByMe = true; });
                    Navigator.pop(context); // Dialog close karo
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("User has been blocked"))
                    );
                  }
                }
              } catch (e) {
                debugPrint("Block Request Error: $e");
              }
            },
            child: const Text("Block", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}