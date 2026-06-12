import 'dart:convert' show base64Decode, base64Encode, jsonEncode;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart' show SharedPreferences;
import '../contsant.dart' show baseUrl;

class UserProfilePage extends StatefulWidget {
  final Map<String, dynamic> userData;
  const UserProfilePage({super.key, required this.userData});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late Map<String, dynamic> localUserData;
  final ImagePicker _picker = ImagePicker();

  // 🔹 Text Controllers
  late TextEditingController _nameController;
  late TextEditingController _collegeController;
  late TextEditingController _courseController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    localUserData = widget.userData;
    // Initial values set kari jo HomeScreen se aayi hain
    _nameController = TextEditingController(text: localUserData['fullName']);
    _collegeController = TextEditingController(text: localUserData['college']);
    _courseController = TextEditingController(text: localUserData['course']);
  }

  // 📸 Image pick function (Aapka original logic)
  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) {
      File imageFile = File(image.path);
      List<int> imageBytes = await imageFile.readAsBytes();
      String base64Image = base64Encode(imageBytes);
      _updateProfilePicture(base64Image);
    }
  }

  // 🚀 Sirf Image update ke liye (Aapka original logic)
  Future<void> _updateProfilePicture(String base64Image) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? myUsername = prefs.getString('my_username');
      final response = await http.post(
        Uri.parse("$baseUrl/update-profile-pic"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"username": myUsername, "profilePic": base64Image}),
      );
      if (response.statusCode == 200) {
        await prefs.setString('profilePic', base64Image);
        setState(() { localUserData['profilePic'] = base64Image; });
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile Picture Updated!")));
      }
    } catch (e) { debugPrint("Upload Error: $e"); }
  }

  // 💾 ✨ Naya: Sabhi details (Name, College, Course) save karne ke liye
  Future<void> _saveAllDetails() async {
    setState(() => _isSaving = true);
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? myUsername = prefs.getString('my_username');

      final response = await http.post(
        Uri.parse("$baseUrl/update-academic"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": myUsername,
          "fullName": _nameController.text,
          "college": _collegeController.text,
          "course": _courseController.text,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile Updated Successfully!")));
          Navigator.pop(context, true); // HomeScreen ko refresh ke liye signal
        }
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider profileImg;
    bool hasImage = localUserData['profilePic'] != null && localUserData['profilePic'].isNotEmpty;
    if (hasImage) {
      try {
        profileImg = MemoryImage(base64Decode(localUserData['profilePic']));
      } catch (e) { profileImg = const NetworkImage("https://i.pravatar.cc/150?img=3"); }
    } else { profileImg = const NetworkImage("https://i.pravatar.cc/150?img=3"); }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(localUserData['username'] ?? "Profile"),
        actions: [
          _isSaving
              ? const Padding(padding: EdgeInsets.all(15), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : IconButton(icon: const Icon(Icons.done_all_rounded), onPressed: _saveAllDetails), // ✨ Save button
        ],
      ),
      body: SingleChildScrollView( // ✨ Scrolling add ki taaki keyboard ke sath issue na ho
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(radius: 60, backgroundColor: const Color(0xFF7B2FF7), backgroundImage: profileImg),
                  Positioned(
                    bottom: 0, right: 0,
                    child: CircleAvatar(
                      radius: 20, backgroundColor: const Color(0xFF7B2FF7),
                      child: IconButton(icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20), onPressed: _pickImage),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // 📝 Editable Fields
            _buildEditableField("Full Name", _nameController, Icons.person),
            const SizedBox(height: 15),
            _buildEditableField("College", _collegeController, Icons.school),
            const SizedBox(height: 15),
            _buildEditableField("Course", _courseController, Icons.book),

            const Divider(height: 40),
            _infoTile(Icons.email, "Email", localUserData['email'] ?? "N/A"),
          ],
        ),
      ),
    );
  }

  // ✨ Editable Text Field Widget
  Widget _buildEditableField(String label, TextEditingController controller, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF7B2FF7)),
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ],
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
        leading: Icon(icon, color: const Color(0xFF7B2FF7)),
        title: Text(label),
        subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))
    );
  }
}