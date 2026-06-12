import 'package:flutter/material.dart';

import 'BlockedUserPage.dart' show BlockedUsersPage;

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  // Toggle state
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Settings",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
          // 🔹 Section 1: Privacy Control (Updated)
          _buildSectionHeader("Privacy Control"),
          _buildSettingItem(
            icon: Icons.block_flipped,
            title: "Blocked Users",
            subtitle: "Manage people you've restricted",
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context)=> BlockedUsersPage()));
            },
          ),

          const Divider(indent: 20, endIndent: 20, height: 40),
          // 🔹 Section 3: More Info
          _buildSectionHeader("Support & Privacy"),
          _buildSettingItem(
            icon: Icons.privacy_tip_outlined,
            title: "Privacy Policy",
            onTap: () {},
          ),
          _buildSettingItem(
            icon: Icons.info_outline_rounded,
            title: "App Version",
            subtitle: "1.0.0+6 Build (Stable)",
            onTap: null,
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // 🔹 Helper: Section Title
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 15),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Color(0xFF7B2FF7),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  // 🔹 Helper: Standard Setting Row
  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.black87, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 12)) : null,
      trailing: onTap != null ? const Icon(Icons.chevron_right, size: 20) : null,
    );
  }

  // 🔹 Helper: Toggle Setting Row
  Widget _buildToggleItem({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.black87, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Switch.adaptive(
        value: value,
        activeColor: const Color(0xFF7B2FF7),
        onChanged: onChanged,
      ),
    );
  }
}