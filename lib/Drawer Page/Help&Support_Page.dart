import 'package:flutter/material.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Help & Support",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 🔹 1. Search Bar for Help Topics
            _buildSearchHeader(),

            const SizedBox(height: 20),

            // 🔹 2. Support Categories
            _buildSupportOption(
              icon: Icons.help_outline_rounded,
              title: "FAQs",
              subtitle: "Common questions about events and chats",
              onTap: () {},
            ),
            _buildSupportOption(
              icon: Icons.bug_report_outlined,
              title: "Report a Bug",
              subtitle: "Found an error? Let us know",
              onTap: () {},
            ),
            _buildSupportOption(
              icon: Icons.mail_outline_rounded,
              title: "Contact Us",
              subtitle: "Get in touch with the Unity team",
              onTap: () {},
            ),
            _buildSupportOption(
              icon: Icons.security_rounded,
              title: "Safety Center",
              subtitle: "How we keep your data safe",
              onTap: () {},
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(20, 30, 20, 15),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "FREQUENTLY ASKED QUESTIONS",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1),
                ),
              ),
            ),

            // 🔹 3. Sample FAQs
            _buildFAQTile("How do I host an event?", "Go to the 'Host' tab and fill in your event details like title, date, and venue."),
            _buildFAQTile("Can anyone see my thoughts?", "Yes, your thoughts are posted on the community wall for all students in your network."),
            _buildFAQTile("How to unblock a user?", "Go to Settings > Privacy Control > Blocked Users and tap unblock."),

            const SizedBox(height: 40),

            // 🔹 4. Social Links or Version Info
            const Text("Follow us for updates", style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildSocialIcon(Icons.language),
                _buildSocialIcon(Icons.camera_alt_outlined),
                _buildSocialIcon(Icons.alternate_email),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // 🔹 Helper: Search Header
  Widget _buildSearchHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: const Color(0xFF7B2FF7).withOpacity(0.05),
      child: Column(
        children: [
          const Text("How can we help you?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 15),
          TextField(
            decoration: InputDecoration(
              hintText: "Search help topics...",
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
    );
  }

  // 🔹 Helper: Support Option Row
  Widget _buildSupportOption({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFF7B2FF7).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: const Color(0xFF7B2FF7)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, size: 20),
    );
  }

  // 🔹 Helper: FAQ Tile
  Widget _buildFAQTile(String question, String answer) {
    return ExpansionTile(
      title: Text(question, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(answer, style: const TextStyle(color: Colors.black54, height: 1.5)),
        ),
      ],
    );
  }

  Widget _buildSocialIcon(IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Icon(icon, color: const Color(0xFF7B2FF7), size: 20),
    );
  }
}