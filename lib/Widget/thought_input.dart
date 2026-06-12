import 'dart:convert';
import 'package:flutter/material.dart';

class ThoughtInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final String? userProfilePic; // 👈 Step 1: Variable declare kiya

  const ThoughtInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.userProfilePic, // 👈 Step 2: Constructor mein add kiya
  });

  @override
  Widget build(BuildContext context) {
    // ✅ Profile Image logic
    ImageProvider profileImg;
    if (userProfilePic != null && userProfilePic!.isNotEmpty) {
      try {
        profileImg = MemoryImage(base64Decode(userProfilePic!));
      } catch (e) {
        profileImg = const NetworkImage("https://i.pravatar.cc/150?img=3");
      }
    } else {
      profileImg = const NetworkImage("https://i.pravatar.cc/150?img=3");
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: Row(
        children: [
          // ✨ Ab ye gola box ke ANDAR hai aur isme user ki DP dikhegi
          CircleAvatar(
            radius: 18,
            backgroundImage: profileImg,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: "Drop a thought...",
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: Color(0xFF7B2FF7)),
            onPressed: onSend,
          ),
        ],
      ),
    );
  }
}