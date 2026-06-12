import 'package:flutter/material.dart';
import 'Modals/chatModel.dart' show getAvatar;
import 'Individual Chat/Individual_Chat.dart';

class OthersProfilePage extends StatelessWidget {
  final Map<String, dynamic> otherUserData;
  final List<dynamic> userThoughts;
  final String token;

  const OthersProfilePage({
    super.key,
    required this.otherUserData,
    required this.userThoughts,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text("@${otherUserData['username']}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildHeaderSection(),
            const SizedBox(height: 10),

            // 1. Message Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton.icon(
                onPressed: () {
                  final String targetUser = otherUserData['username'] ?? otherUserData['Username'] ?? "";
                  final String targetPic = otherUserData['profilePic'] ?? "";
                  if (targetUser.isNotEmpty) {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => IndividualChatPage(
                          userName: targetUser,
                          profilePic: targetPic,
                          token: token,
                        )
                    ));
                  }
                },
                icon: const Icon(Icons.chat_bubble_rounded, size: 18),
                label: const Text("Message Student"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B2FF7),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
            ),

            const SizedBox(height: 15),

            const SizedBox(height: 20),

            // Timeline section hata diya taaki loading fast ho
            const Text("Profile Verified by Unity Team", style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // _buildHeaderSection aur _infoTile aapka bilkul same rahega
  Widget _buildHeaderSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          getAvatar(otherUserData['profilePic'], radius: 50),
          const SizedBox(height: 15),
          Text(otherUserData['fullName'] ?? "Unity Student",
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _infoTile(Icons.account_balance_rounded, "College", otherUserData['college'] ?? otherUserData['College'] ?? "Not Set"),
              _infoTile(Icons.auto_stories_rounded, "Course", otherUserData['course'] ?? otherUserData['Course'] ?? "Not Set"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF7B2FF7), size: 24),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(value, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}