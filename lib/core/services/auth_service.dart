import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../constants/constants.dart';

class AuthService extends ChangeNotifier {
  // Sign up
  Future<http.Response> signup({
    required String name,
    required String email,
    required String password,
    required String mobile,
    required String gender,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/auth/signup");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "password": password,
        "mobileNumber": mobile,
        "gender": gender,
      }),
    );

    return response;
  }

  // Login
  Future<http.Response> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/auth/login");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email, "password": password}),
    );

    return response;
  }

  // Example: Get user list (authenticated)
  static Future<http.Response> getUsers(String token) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/get-users");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({"page": 1, "pageSize": 10, "searchCriteria": ""}),
    );

    return response;
  }
}
