import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart' show SharedPreferences;
import '../HomeScreen/HomeScreenPage.dart';
import '../contsant.dart' show baseUrl;

class EducationDetails extends StatefulWidget {
  final String email;
  final String username;
  final String fullName; // 👈 Step 1: Variable add kiya


  const EducationDetails({
    super.key,
    required this.email,
    required this.username,
    required this.fullName, // 👈 Step 2: Required banaya

  });


  @override
  State<EducationDetails> createState() => _EducationDetailsState();
}


class _EducationDetailsState extends State<EducationDetails> {
  String? selectedCollege;
  bool showOtherTextField = false;
  File? _idCardImage;
  final List<String> colleges = ["Lovely Professional University(LPU)", "Chandigarh University(CU)", "Amity University", "Chitkara University", "Other"];

  String? selectedCourse; // 👈 Naya variable
  final List<String> courses = ["B.Tech", "BCA", "MBA", "B.Com", "B.Sc", "Other"]; // 👈 Courses ki list

  // 🚀 Final Register API Call
  Future<void> _handleFinalRegister() async {
    if (selectedCollege == null || selectedCourse == null) { // 👈 Course check add kiya
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a college")));
      return;
    }
    //for image save
    String base64Image = "";
    if (_idCardImage != null) {
      // 📸 Image ko Base64 string mein badlo
      List<int> imageBytes = await _idCardImage!.readAsBytes();
      base64Image = base64Encode(imageBytes);
    }

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/register"),
        body: jsonEncode({
          "email": widget.email,
          "username": widget.username,
          "fullName": widget.fullName,
          "college": selectedCollege,
          "course": selectedCourse, // 👈 Ye nayi field add ki
          "profilePic": base64Image,
        }),
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String token = data['token'];

        // ✅ FIX: SharedPreferences mein token save karein
        SharedPreferences prefs = await SharedPreferences.getInstance();
        // await prefs.setString('auth_token', token);
        await prefs.setString('token', token);
        // await prefs.setString('my_username', widget.username); // 👈 Apna username bhi save karein
        await prefs.setString('my_username', widget.username);

        log("✅ Registered & Saved! Token: $token");

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => HomeScreen(token: token)),
              (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Registration Failed")));
      }
    } catch (e) {
      log("Error: $e");
    }
  } // 👈 Ye bracket missing tha pichli baar

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await showModalBottomSheet<XFile>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.photo_library), title: const Text('Gallery'), onTap: () async => Navigator.pop(context, await picker.pickImage(source: ImageSource.gallery))),
            ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Camera'), onTap: () async => Navigator.pop(context, await picker.pickImage(source: ImageSource.camera))),
          ],
        ),
      ),
    );
    if (image != null) setState(() => _idCardImage = File(image.path));
  }
// ... (DashedRectPainter aur build method same rahenge)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: const BackButton(color: Colors.black)),
      extendBodyBehindAppBar: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [const Color(0xFF7B2FF7).withOpacity(0.05), Colors.white], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  const SizedBox(height: 80),
                  const Icon(Icons.school_rounded, size: 80, color: Color(0xFF7B2FF7)),
                  const SizedBox(height: 20),
                  const Text("Academic Info", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                  const Text("Verify your college status", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 40),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.shade200)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCollege,
                        hint: const Text("Select College"),
                        isExpanded: true,
                        items: colleges.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                        onChanged: (newValue) => setState(() { selectedCollege = newValue; showOtherTextField = (newValue == "Other"); }),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.shade200)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCourse,
                        hint: const Text("Select Course"),
                        isExpanded: true,
                        items: courses.map((String value) => DropdownMenuItem<String>(value: value, child: Text(value))).toList(),
                        onChanged: (newValue) => setState(() { selectedCourse = newValue; }),
                      ),
                    ),
                  ),

                  if (showOtherTextField) ...[const SizedBox(height: 16), _buildTextField(hint: "Enter College Name", icon: Icons.edit_note)],

                  const SizedBox(height: 16),

                  GestureDetector(
                    onTap: _pickImage,
                    child: CustomPaint(
                      painter: DashedRectPainter(color: const Color(0xFF7B2FF7).withOpacity(0.5)),
                      child: Container(
                        height: 160, width: double.infinity,
                        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(15)),
                        child: _idCardImage == null
                            ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.cloud_upload_outlined, size: 40, color: Color(0xFF7B2FF7)), SizedBox(height: 8), Text("Upload College ID Card", style: TextStyle(color: Colors.grey))])
                            : ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.file(_idCardImage!, fit: BoxFit.cover)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _handleFinalRegister,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B2FF7),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: const Text("Submit", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({required String hint, required IconData icon}) {
    return TextField(
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF7B2FF7)),
        hintText: hint,
        filled: true,
        fillColor: Colors.grey.shade50,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF7B2FF7), width: 2)),
      ),
    );
  }
}

class DashedRectPainter extends CustomPainter {
  final Color color;
  DashedRectPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    double dashWidth = 8, dashSpace = 4;
    final paint = Paint()..color = color..strokeWidth = 2..style = PaintingStyle.stroke;
    RRect rrect = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(15));
    Path path = Path()..addRRect(rrect);
    Path dashPath = Path();
    for (var metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        dashPath.addPath(metric.extractPath(distance, distance + dashWidth), Offset.zero);
        distance += dashWidth + dashSpace;
      }
    }
    canvas.drawPath(dashPath, paint);
  }
  @override
  bool shouldRepaint(DashedRectPainter oldDelegate) => oldDelegate.color != color;
}