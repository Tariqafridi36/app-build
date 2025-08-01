import 'dart:convert';
import '../constants/constants.dart';
import 'package:http/http.dart' as http;

class ChatService {
  static Future<http.Response> addMessage({
    required String toUserId,
    required String message,
    required String token,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/chat/add-message");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({"toUserId": toUserId, "message": message}),
    );

    return response;
  }

  static Future<http.Response> getMessages({
    required String toUserId,
    required String token,
    required int page,
    required int pageSize,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/chat/get-messages");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({
        "toUserId": toUserId,
        'page': page,
        'pageSize': pageSize,
      }),
    );

    return response;
  }
}
