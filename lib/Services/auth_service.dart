import 'dart:convert';
import 'package:http/http.dart' as http;
import '../contsant.dart'; // constant.dart se baseUrl lene ke liye

class AuthService {
  // 🔹 BaseUrl ab constant.dart se aayega (jo aapne pehle hi set kiya hai)

  // 1️⃣ Users ki list laane ke liye (Taki chatting kisse karni hai pata chale)
  static Future<List<dynamic>> getAllUsers() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/users"));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // 2️⃣ Login function (Backend ke logic ke hisab se)
  static Future<String?> login(String username) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"username": username}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["token"];
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}