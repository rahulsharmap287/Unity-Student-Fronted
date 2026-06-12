import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../contsant.dart';
import 'Education_Details.dart';
import 'SmartLoginPage.dart' show SmartLoginPage;

class LogInPage extends StatefulWidget {
  const LogInPage({super.key});

  @override
  State<LogInPage> createState() => _LogInPageState();
}

class _LogInPageState extends State<LogInPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();

  bool isUsernameTaken = false;
  bool isOtpSent = false;
  bool isOtpVerified = false;
  String? suggestedUsername;

  // 1️⃣ Backend se Username availability check karna
  Future<void> _checkUsernameRealTime(String value) async {
    if (value.isEmpty) return;
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/check-username"),
        body: jsonEncode({"username": value}),
        headers: {"Content-Type": "application/json"},
      );
      final data = jsonDecode(response.body);
      setState(() {
        isUsernameTaken = !data['available'];
        suggestedUsername = isUsernameTaken ? "${value}_${DateTime.now().millisecond % 100}" : null;
      });
    } catch (e) {
      debugPrint("Error checking username: $e");
    }
  }

  // 2️⃣ OTP Send karne ki API Call
  Future<void> _handleSendOtp() async {
    if (!_emailController.text.contains("@")) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid Email")));
      return;
    }
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/send-otp"),
        body: jsonEncode({"email": _emailController.text}),
        headers: {"Content-Type": "application/json"},
      );
      if (response.statusCode == 200) {
        setState(() => isOtpSent = true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("OTP Sent Successfully!")));
      }
    } catch (e) {
      debugPrint("Error sending OTP: $e");
    }
  }

  // 3️⃣ OTP Verify karne ki API Call
  Future<void> _handleVerifyOtp() async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/verify-otp"),
        body: jsonEncode({
          "email": _emailController.text,
          "otp": _otpController.text,
        }),
        headers: {"Content-Type": "application/json"},
      );
      if (response.statusCode == 200) {
        setState(() => isOtpVerified = true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("OTP Verified!")));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid OTP")));
      }
    } catch (e) {
      debugPrint("Error verifying OTP: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [const Color(0xFF7B2FF7).withOpacity(0.05), Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 50),
                  Hero(
                    tag: 'login-img',
                    child: SizedBox(
                      height: 150,
                      child: Image.asset(
                        'assets/images/login.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.person_pin_circle, size: 80, color: Color(0xFF7B2FF7)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text("Welcome Back", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Color(0xFF2D2D2D))),
                  const Text("Fill in your details to continue", style: TextStyle(color: Colors.grey, fontSize: 16)),
                  const SizedBox(height: 30),

                  _buildTextField(controller: _fullNameController, hint: "Full Name", icon: Icons.person_outline),
                  const SizedBox(height: 16),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        controller: _usernameController,
                        hint: "Username",
                        icon: Icons.alternate_email,
                        onChanged: _checkUsernameRealTime,
                      ),
                      if (isUsernameTaken)
                        Padding(
                          padding: const EdgeInsets.only(left: 10, top: 5),
                          child: Text("Username exists. Try: $suggestedUsername", style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: _emailController,
                    hint: "College Email Address",
                    icon: Icons.email_outlined,
                    suffix: TextButton(
                      onPressed: _handleSendOtp,
                      child: Text(isOtpSent ? "Resend" : "Get OTP", style: const TextStyle(color: Color(0xFF7B2FF7), fontWeight: FontWeight.bold)),
                    ),
                  ),

                  if (isOtpSent) ...[
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _otpController,
                      hint: "Enter OTP",
                      icon: Icons.lock_outline,
                      suffix: isOtpVerified
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : TextButton(
                        onPressed: _handleVerifyOtp,
                        child: const Text("Verify", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],

                  const SizedBox(height: 30),

                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: (isOtpVerified && !isUsernameTaken && _usernameController.text.isNotEmpty)
                          ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => EducationDetails(
                            email: _emailController.text,
                            username: _usernameController.text,
                            fullName: _fullNameController.text, // 👈 Ye add kiya
                          )),
                        );
                      } : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B2FF7),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey.shade300,
                        minimumSize: const Size(110, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text("Next", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  TextButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const SmartLoginPage()));
                    },
                    child: const Text(
                      "Already have an account? Sign in",
                      style: TextStyle(color: Color(0xFF7B2FF7), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({required String hint, required IconData icon, Widget? suffix, TextEditingController? controller, Function(String)? onChanged}) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF7B2FF7), size: 20),
        suffixIcon: suffix,
        hintText: hint,
        filled: true,
        fillColor: Colors.grey.shade50,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF7B2FF7), width: 2)),
      ),
    );
  }
}



