import 'dart:convert';
import '../constants/constants.dart';
import 'package:http/http.dart' as http;

class UserService {
  // all users
  Future<http.Response> userList({
    required String pageNumber,
    required String pageSize,
    required String searchCriteria,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/get-users");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "page": pageNumber,
        "pageSize": pageSize,
        "searchCriteria": searchCriteria,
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

  static Future<http.Response> getUsers(
    String token,
    int pageNumber,
    int pageSize,
    String type,
  ) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/get-users");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({
        "page": pageNumber,
        "pageSize": pageSize,
        "type": type,
      }),
    );

    return response;
  }

  static Future<http.Response> getFilterUsers(
    String token,
    int pageNumber,
    int pageSize,
    String searchItem,
  ) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/get-fitler-users");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({
        "page": pageNumber,
        "pageSize": pageSize,
        "searchItem": searchItem,
      }),
    );

    return response;
  }

  // user detail
  static Future<http.Response> getUserDetail(
    String userId,
    String token,
  ) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/get-user-bio-data");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({"userId": userId}),
    );

    return response;
  }

  static Future<http.Response> sendConnectionRequest({
    required String requesterId,
    required String type,
    required String token,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/add-connection");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({"requesterId": requesterId, "type": type}),
    );

    return response;
  }

  static Future<http.Response> acceptRejectConnectionRequest({
    required String requestId,
    required String status,
    required String token,
  }) async {
    final url = Uri.parse(
      "${ApiConstants.baseUrl}/client/accept-reject-request",
    );

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({"requestId": requestId, "status": status}),
    );

    return response;
  }

  static Future<http.Response> getMyRequests({
    required String requestType,
    required String token,
    required int page,
    required int pageSize,
  }) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/client/get-my-requests");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({
        "requestType": requestType,
        "page": page,
        "pageSize": pageSize,
      }),
    );

    return response;
  }

  static Future<http.Response> getMyPendingRequests({
    required String requestType,
    required String token,
    required int page,
    required int pageSize,
  }) async {
    final url = Uri.parse(
      "${ApiConstants.baseUrl}/client/get-pending-requests",
    );

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode({
        "requestType": requestType,
        "page": page,
        "pageSize": pageSize,
      }),
    );

    return response;
  }
}
