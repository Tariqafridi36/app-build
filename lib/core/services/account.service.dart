import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/constants.dart';

class AccountService {
  // get my bio data
  static Future<http.Response> getBioData(String token) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/account/get-bio-data");

    final response = await http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
    );

    return response;
  }

  static Future<http.Response> updateBioBasicData(
    String token,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse(
      "${ApiConstants.baseUrl}/account/update-personal-info",
    );

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );

    return response;
  }

  static Future<http.Response> updatePartnerPreferenceData(
    String token,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse(
      "${ApiConstants.baseUrl}/account/update-partner-info",
    );

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );

    return response;
  }

  static Future<http.Response> updateEducationAndCareerData(
    String token,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse(
      "${ApiConstants.baseUrl}/account/update-education-info",
    );

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );

    return response;
  }

  static Future<http.Response> updateFamiltyData(
    String token,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse("${ApiConstants.baseUrl}/account/update-family-info");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );

    return response;
  }

  static Future<http.Response> updateLifeStyleData(
    String token,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse(
      "${ApiConstants.baseUrl}/account/update-lifestyle-info",
    );

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );

    return response;
  }

  static Future<http.StreamedResponse> updateProfilePhoto({
    required String token,
    required String filePath,
    required String baseName,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/account/profile-upload');
    final request = http.MultipartRequest('POST', url);

    // Attach headers
    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'Content-Type': 'multipart/form-data',
    });

    // Attach file
    final file = await http.MultipartFile.fromPath(
      'files',
      filePath,
      filename: baseName,
    );

    request.files.add(file);

    return await request.send();
  }

  static Future<http.StreamedResponse> uploadGalleryPhotos({
    required String token,
    required List<String> filePaths,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/account/other-upload');
    final request = http.MultipartRequest('POST', url);

    // Headers
    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'Content-Type': 'multipart/form-data',
    });

    // Attach multiple files
    for (var path in filePaths) {
      final file = await http.MultipartFile.fromPath(
        'files', // Make sure this matches what your backend expects (e.g., 'gallery')
        path,
        filename: path.split('/').last,
      );
      request.files.add(file);
    }

    return await request.send();
  }

  static Future<http.Response> deleteProfilePhoto({
    required String token,
  }) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}/account/profile-photo-delete',
    );
    final response = await http.delete(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },

      // body: jsonEncode(body),
    );

    return response;
  }

  static Future<http.Response> deleteOtherPhoto({
    required String token,
    required String filePath,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/account/other-photo-delete');
    final response = await http.delete(
      url,
      headers: {
        "Content-Type": "application/json",
        "authorization": "Bearer $token",
      },

      body: jsonEncode({"filePath": filePath}),
    );

    return response;
  }
}
