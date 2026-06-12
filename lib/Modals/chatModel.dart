
import 'dart:convert' show base64Decode;
import 'package:flutter/material.dart';

enum RequestStatus { none, requested, accepted }

class ChatUserModel {
  final String name;
  final String profilePic;
  final String lastMessage;
  final RequestStatus status;
  final int unreadCount;
  final DateTime lastMessageTime;
  bool hasNewMessage; // 👈 Aise likho, 'final' mat lagao
  final bool isMuted; // 👈 Step 1: Nayi field add karein

  ChatUserModel({
    required this.name,
    this.profilePic = "",
    this.lastMessage = "",
    this.status = RequestStatus.none,
    this.unreadCount = 0,
    required this.lastMessageTime,
    this.hasNewMessage = false,
    this.isMuted = false, // 👈 Step 2: Default false rakhein
  });
}

// ✅ Global helper function jo har page par kaam karega
Widget getAvatar(String? base64Str, {double radius = 25}) {
  bool hasImg = base64Str != null && base64Str.isNotEmpty;
  return CircleAvatar(
    radius: radius,
    backgroundColor: const Color(0xFF7B2FF7),
    backgroundImage: hasImg ? MemoryImage(base64Decode(base64Str)) : null,
    child: !hasImg ? const Icon(Icons.person, color: Colors.white) : null,
  );
}