import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../contsant.dart' show baseUrl;

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  WebSocketChannel? _channel; // 👈 Private rakha

  // 🔹 StreamController jo poori app mein messages distribute karega
  final _messageController = StreamController<dynamic>.broadcast();
  Stream<dynamic> get messages => _messageController.stream;

  void connect(String token) {
    // 🔹 "ws" protocol logic (http://192.168.1.15:8080 -> ws://192.168.1.15:8080)
    // final wsUrl = baseUrl.replaceFirst("http://", "ws://");
    String wsUrl = baseUrl
        .replaceFirst("https://", "wss://") // Render ke liye zaroori hai
        .replaceFirst("http://", "ws://");  // Localhost ke liye

    _channel = WebSocketChannel.connect(
      Uri.parse("$wsUrl/ws?token=$token"),
    );

    // 👈 WebSocket ki stream ko listen karke controller mein daalna
    _channel!.stream.listen(
          (data) {
        _messageController.add(data);
      },
      onError: (error) => print("WS Error: $error"),
      onDone: () => print("WS Connection Closed"),
    );
  }

  // void sendMessage({
  //   required String to,
  //   required String text,
  //   String? replyToId, // 👈 Optional rakha taaki purana code na tute
  //   String? replyText, // 👈 Optional rakha
  // }) {
  //   if (_channel != null) {
  //     final msg = {
  //       "to": to,
  //       "text": text,
  //       "replyToId": replyToId ?? "", // 👈 Backend ko bhejne ke liye
  //       "replyText": replyText ?? "", // 👈 Backend ko bhejne ke liye
  //     };
  //     _channel!.sink.add(jsonEncode(msg));
  //   }
  // }

  void sendMessage({
    required String from, // 👈 Ye add kiya taaki backend ko pata chale sender kaun hai
    required String to,
    required String text,
    String? replyToId,
    String? replyText,
  }) {
    if (_channel != null) {
      final msg = {
        "type": "chat_message", // 👈 SABSE ZAROORI: Backend iske bina save nahi karega
        "from": from,          // 👈 Sender ka username
        "to": to,
        "text": text,
        "replyToId": replyToId ?? "",
        "replyText": replyText ?? "",
      };
      _channel!.sink.add(jsonEncode(msg));
    }
  }

  void disconnect() {
    _channel?.sink.close();
  }
}

