import 'package:carousel_slider/carousel_options.dart';
import 'package:carousel_slider/carousel_slider.dart' show CarouselSlider;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../HomeScreen/HomeScreenPage.dart' show HomeScreen;
import '../contsant.dart';
import 'LoginPage.dart';

class SmartLoginPage extends StatefulWidget {
  const SmartLoginPage({super.key});

  @override
  State<SmartLoginPage> createState() => _SmartLoginPageState();
}

class _SmartLoginPageState extends State<SmartLoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool isOtpSent = false;
  bool isLoading = false;

  // 1️⃣ OTP Send karne ka function
  Future<void> _handleSendOtp() async {
    if (!_emailController.text.contains("@")) {
      _showSnack("Please enter a valid email");
      return;
    }
    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/send-otp"),
        body: jsonEncode({"email": _emailController.text}),
        headers: {"Content-Type": "application/json"},
      );
      if (response.statusCode == 200) {
        setState(() => isOtpSent = true);
        _showSnack("OTP Sent to ${_emailController.text}");
      }
    } catch (e) {
      _showSnack("Connection Error!");
    } finally {
      setState(() => isLoading = false);
    }
  }

  // 2️⃣ OTP Verify aur Smart Routing logic
  Future<void> _handleVerifyOtp() async {
    if (_otpController.text.isEmpty) return;

    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/verify-otp"),
        body: jsonEncode({
          "email": _emailController.text,
          "otp": _otpController.text,
        }),
        headers: {"Content-Type": "application/json"},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['status'] == 'old_user') {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', data['token']);
          await prefs.setString('my_username', data['username']);

          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                  builder: (_) => HomeScreen(
                    token: data['token'],
                    // Agar aapka HomeScreen username bhi leta hai toh wo yahan pass karein
                  )
              ),
                  (route) => false, // Taaki user back karke login par na aa sake
            );
          }
        } else {
          // 🆕 NEW USER: Go to Registration
          _showSnack("Account not found. Please register.");
          if (mounted) {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LogInPage()));
          }
        }
      } else {
        _showSnack("Invalid OTP!");
      }
    } catch (e) {
      _showSnack("Error: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: Colors.black),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          children: [
            const SizedBox(height: 20),
            CarouselSlider(
              options: CarouselOptions(
                height: 160,
                autoPlay: true, // 👈 Automatic slide hota rahega
                enlargeCenterPage: false,
                viewportFraction: 1.0,
                aspectRatio: 16/9,
                autoPlayInterval: const Duration(seconds: 3),
                autoPlayAnimationDuration: const Duration(milliseconds: 800),
                autoPlayCurve: Curves.fastOutSlowIn,
              ),
              items: [
                'assets/images/LPU.png',
                'assets/images/CU.png',
                'assets/images/BHU.png',
                'assets/images/Chitkara_University.png',
                'assets/images/Amity-University.jpg',
              ].map((imagePath) {
                return Builder(
                  builder: (BuildContext context) {
                    return Container(
                      width: MediaQuery.of(context).size.width,
                      margin: const EdgeInsets.symmetric(horizontal: 5.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.cover, // ✨ Professional look ke liye pure box mein fit
                          // Agar image load na ho toh fallback
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: const Color(0xFF7B2FF7).withOpacity(0.1),
                            child: const Icon(Icons.school, color: Color(0xFF7B2FF7), size: 50),
                          ),
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 30),
            const Text("Welcome Back", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const Text("Sign in to your existing account", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 40),

            // Email Field
            _buildTextField(
              controller: _emailController,
              hint: "Registered Email",
              icon: Icons.email_outlined,
              suffix: TextButton(
                onPressed: isLoading ? null : _handleSendOtp,
                child: Text(isOtpSent ? "Resend" : "Get OTP", style: const TextStyle(color: Color(0xFF7B2FF7), fontWeight: FontWeight.bold)),
              ),
            ),

            if (isOtpSent) ...[
              const SizedBox(height: 20),
              // OTP Field
              _buildTextField(
                controller: _otpController,
                hint: "Enter 6-digit OTP",
                icon: Icons.lock_outline,
              ),
            ],

            const SizedBox(height: 40),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: (isOtpSent && !isLoading) ? _handleVerifyOtp : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B2FF7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Sign In", style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({required String hint, required IconData icon, Widget? suffix, TextEditingController? controller}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF7B2FF7)),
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

// // NEW
//
//
// import 'package:carousel_slider/carousel_options.dart';
// import 'package:carousel_slider/carousel_slider.dart' show CarouselSlider;
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';
// import '../ChatPage.dart';
// import '../HomeScreen/HomeScreenPage.dart' show HomeScreen;
// import '../contsant.dart';
// import 'LoginPage.dart';
//
// class SmartLoginPage extends StatefulWidget {
//   const SmartLoginPage({super.key});
//
//   @override
//   State<SmartLoginPage> createState() => _SmartLoginPageState();
// }
//
// class _SmartLoginPageState extends State<SmartLoginPage> {
//   final TextEditingController _emailController = TextEditingController();
//   final TextEditingController _otpController = TextEditingController();
//
//   bool isOtpSent = false;
//   bool isLoading = false;
//
//   // 1️⃣ OTP Send karne ka function
//   Future<void> _handleSendOtp() async {
//     if (!_emailController.text.contains("@")) {
//       _showSnack("Please enter a valid email");
//       return;
//     }
//     setState(() => isLoading = true);
//     try {
//       final response = await http.post(
//         Uri.parse("$baseUrl/send-otp"),
//         body: jsonEncode({"email": _emailController.text}),
//         headers: {"Content-Type": "application/json"},
//       );
//       if (response.statusCode == 200) {
//         setState(() => isOtpSent = true);
//         _showSnack("OTP Sent to ${_emailController.text}");
//       }
//     } catch (e) {
//       _showSnack("Connection Error!");
//     } finally {
//       setState(() => isLoading = false);
//     }
//   }
//
//   // 2️⃣ OTP Verify aur Smart Routing logic
//   Future<void> _handleVerifyOtp() async {
//     if (_otpController.text.isEmpty) return;
//
//     setState(() => isLoading = true);
//     try {
//       final response = await http.post(
//         Uri.parse("$baseUrl/verify-otp"),
//         body: jsonEncode({
//           "email": _emailController.text,
//           "otp": _otpController.text,
//         }),
//         headers: {"Content-Type": "application/json"},
//       );
//
//       final data = jsonDecode(response.body);
//
//       if (response.statusCode == 200) {
//         if (data['status'] == 'old_user') {
//           SharedPreferences prefs = await SharedPreferences.getInstance();
//           await prefs.setString('token', data['token']);
//           await prefs.setString('my_username', data['username']);
//
//           if (mounted) {
//             Navigator.pushAndRemoveUntil(
//               context,
//               MaterialPageRoute(
//                   builder: (_) => HomeScreen(
//                     token: data['token'],
//                   )
//               ),
//                   (route) => false,
//             );
//           }
//         } else {
//           _showSnack("Account not found. Please register.");
//           if (mounted) {
//             Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LogInPage()));
//           }
//         }
//       } else {
//         _showSnack("Invalid OTP!");
//       }
//     } catch (e) {
//       _showSnack("Error: $e");
//     } finally {
//       setState(() => isLoading = false);
//     }
//   }
//
//   void _showSnack(String msg) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       extendBodyBehindAppBar: true, // ✨ AppBar background ke upar dikhegi
//       appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: Colors.white),
//       body: Container(
//         height: double.infinity,
//         width: double.infinity,
//         // 🎨 ✨ Deep Midnight Professional Gradient Background
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               Color(0xFF0F172A), // Deep Navy Blue
//               Color(0xFF1E293B), // Slate Grey-Blue
//               Color(0xFF334155), // Lighter Slate
//             ],
//           ),
//         ),
//         child: SafeArea(
//           child: SingleChildScrollView(
//             padding: const EdgeInsets.symmetric(horizontal: 30),
//             child: Column(
//               children: [
//                 const SizedBox(height: 20),
//                 // 🎡 Professional Carousel
//                 CarouselSlider(
//                   options: CarouselOptions(
//                     height: 180,
//                     autoPlay: true,
//                     enlargeCenterPage: true,
//                     viewportFraction: 1.0,
//                     aspectRatio: 16/9,
//                     autoPlayInterval: const Duration(seconds: 3),
//                     autoPlayAnimationDuration: const Duration(milliseconds: 800),
//                     autoPlayCurve: Curves.fastOutSlowIn,
//                   ),
//                   items: [
//                     'assets/images/LPU.png',
//                     'assets/images/CU.png',
//                     'assets/images/BHU.png',
//                     'assets/images/Chitkara_University.png',
//                     'assets/images/Amity-University.jpg',
//                   ].map((imagePath) {
//                     return Builder(
//                       builder: (BuildContext context) {
//                         return Container(
//                           width: MediaQuery.of(context).size.width,
//                           decoration: BoxDecoration(
//                             borderRadius: BorderRadius.circular(20),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.black.withOpacity(0.3),
//                                 blurRadius: 15,
//                                 offset: const Offset(0, 8),
//                               ),
//                             ],
//                           ),
//                           child: ClipRRect(
//                             borderRadius: BorderRadius.circular(20),
//                             child: Image.asset(
//                               imagePath,
//                               fit: BoxFit.cover,
//                               errorBuilder: (context, error, stackTrace) => Container(
//                                 color: Colors.white10,
//                                 child: const Icon(Icons.school, color: Colors.white30, size: 50),
//                               ),
//                             ),
//                           ),
//                         );
//                       },
//                     );
//                   }).toList(),
//                 ),
//                 const SizedBox(height: 40),
//                 const Text("Unity Student", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.2)),
//                 const Text("Sign in to your existing account", style: TextStyle(color: Colors.white60, fontSize: 15)),
//                 const SizedBox(height: 50),
//
//                 // Email Field ✨ Professional Transparency
//                 _buildTextField(
//                   controller: _emailController,
//                   hint: "Registered Email",
//                   icon: Icons.alternate_email_rounded,
//                   suffix: TextButton(
//                     onPressed: isLoading ? null : _handleSendOtp,
//                     child: Text(isOtpSent ? "Resend" : "Get OTP", style: const TextStyle(color: Color(0xFF7B2FF7), fontWeight: FontWeight.bold)),
//                   ),
//                 ),
//
//                 if (isOtpSent) ...[
//                   const SizedBox(height: 20),
//                   // OTP Field
//                   _buildTextField(
//                     controller: _otpController,
//                     hint: "6-Digit OTP Code",
//                     icon: Icons.verified_user_outlined,
//                   ),
//                 ],
//
//                 const SizedBox(height: 50),
//
//                 // Action Button
//                 SizedBox(
//                   width: double.infinity,
//                   height: 58,
//                   child: ElevatedButton(
//                     onPressed: (isOtpSent && !isLoading) ? _handleVerifyOtp : null,
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF7B2FF7),
//                       foregroundColor: Colors.white,
//                       elevation: 8,
//                       shadowColor: const Color(0xFF7B2FF7).withOpacity(0.4),
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
//                     ),
//                     child: isLoading
//                         ? const CircularProgressIndicator(color: Colors.white)
//                         : const Text("Sign In", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
//                   ),
//                 ),
//                 const SizedBox(height: 30),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   // ✨ Refined Professional Field
//   Widget _buildTextField({required String hint, required IconData icon, Widget? suffix, TextEditingController? controller}) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white.withOpacity(0.05),
//         borderRadius: BorderRadius.circular(18),
//       ),
//       child: TextField(
//         controller: controller,
//         style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
//         decoration: InputDecoration(
//           prefixIcon: Icon(icon, color: Colors.white38, size: 22),
//           suffixIcon: suffix,
//           hintText: hint,
//           hintStyle: const TextStyle(color: Colors.white24, fontSize: 14),
//           border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
//           enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
//           focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFF7B2FF7), width: 1.5)),
//           contentPadding: const EdgeInsets.symmetric(vertical: 18),
//         ),
//       ),
//     );
//   }
// }