import 'dart:convert';
import 'dart:io';
import 'package:mobile/screens/profile/account_setting.dart';
import 'package:mobile/widgets/app_bar_default.dart';
import '../auth/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/account.service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jwt_decode/jwt_decode.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';

class ProfileScreen extends StatefulWidget {
  final String title;
  const ProfileScreen({super.key, required this.title});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _userName = "Loading...";
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  bool isUploading = false;
  String? _uploadedImageUrl;
  bool isLoading = true;
  Map<String, dynamic>? user;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    fetchBioData();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token != null && token.isNotEmpty) {
      Map<String, dynamic> payload = Jwt.parseJwt(token);
      setState(() {
        _userName = payload['name'] ?? 'N/A';
      });
    } else {
      setState(() {
        _userName = 'N/A';
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> fetchBioData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final response = await AccountService.getBioData(token);

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        final profilePhoto = jsonData["data"]["profilePhoto"];
        final fileData = jsonDecode(profilePhoto);
        final path = fileData["path"];

        setState(() {
          user = jsonData['data'] ?? {};
          isLoading = false;
          _uploadedImageUrl =
              "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}";
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _uploadPhotoToServer(context) async {
    if (_imageFile == null) return;

    setState(() => isUploading = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    try {
      final streamedResponse = await AccountService.updateProfilePhoto(
        token: token,
        filePath: _imageFile!.path,
        baseName: basename(_imageFile!.path),
      );

      final response = await http.Response.fromStream(streamedResponse);
      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 && responseBody["code"] == 200) {
        final data = responseBody["data"];
        final fileData = jsonDecode(data);
        final path = fileData["path"];

        setState(() {
          _uploadedImageUrl =
              "${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}";
          _imageFile = null;
          isUploading = false;
        });

        _showSnackBar("Photo uploaded successfully!", context);
      } else {
        _showSnackBar("Upload failed: ${response.statusCode}", context);
      }
    } catch (e) {
      setState(() => isUploading = false);
      _showSnackBar("Upload error: $e", context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: DefaultAppBar(title: "Profile", subtitle: "Account & Settings"),
        body: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar with upload button
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      GestureDetector(
                        onTap: () => _showImageSourceOptions(context),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: const Color.fromARGB(
                            255,
                            247,
                            246,
                            246,
                          ),
                          backgroundImage: _imageFile != null
                              ? FileImage(_imageFile!)
                              : _uploadedImageUrl != null
                              ? NetworkImage(_uploadedImageUrl!)
                              : null,
                          child: _imageFile == null && _uploadedImageUrl == null
                              ? const Icon(
                                  Icons.camera_alt,
                                  size: 40,
                                  color: Colors.grey,
                                )
                              : null,
                        ),
                      ),
                      if (_imageFile != null)
                        Positioned(
                          child: ElevatedButton(
                            onPressed: isUploading
                                ? null
                                : () => _uploadPhotoToServer(context),
                            style: ElevatedButton.styleFrom(
                              shape: const CircleBorder(),
                              padding: const EdgeInsets.all(12),
                              // backgroundColor: Theme.of(context).primaryColor,
                              elevation: 4,
                            ),
                            child: isUploading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.upload, color: Colors.white),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(width: 16),

                  // User name on the right
                  Expanded(
                    child: Text(
                      _userName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Tabs
            Expanded(
              child: TabBarView(
                children: [
                  // Manage Account
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildListTile(
                        icon: Icons.settings,
                        title: "Account Settings",
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            barrierColor: Colors.black.withOpacity(0.2),
                            builder: (context) => ProfileSettingsModal(
                              userData: user,
                              isLoading: false,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildListTile(
                        icon: Icons.lock_outline,
                        title: "Change Password",
                        onTap: () {},
                      ),
                      const SizedBox(height: 8),
                      _buildListTile(
                        icon: Icons.delete_outline,
                        title: "Delete Account",
                        onTap: () {},
                      ),
                      const SizedBox(height: 8),

                      _buildListTile(
                        icon: Icons.logout,
                        title: "Logout",
                        onTap: () => _logout(context),
                      ),
                    ],
                  ),

                  // Support
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildListTile(
                        icon: Icons.help_outline,
                        title: "Help Center",
                        onTap: () {},
                      ),
                      _buildListTile(
                        icon: Icons.feedback_outlined,
                        title: "Send Feedback",
                        onTap: () {},
                      ),
                      _buildListTile(
                        icon: Icons.info_outline,
                        title: "About Us",
                        onTap: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteProfilePhoto(context) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    try {
      final response = await AccountService.deleteProfilePhoto(token: token);

      if (response.statusCode == 200) {
        setState(() {
          _uploadedImageUrl = null;
          _imageFile = null;
        });
        _showSnackBar("Photo deleted successfully", context);
      } else {
        _showSnackBar("Failed to delete photo", context);
      }
    } catch (e) {
      _showSnackBar("Error deleting photo: $e", context);
    }
  }

  void _showImageSourceOptions(BuildContext context) {
    final hasPhoto = _uploadedImageUrl != null || _imageFile != null;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              if (hasPhoto)
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: const Text("Change Photo"),
                  onTap: () {
                    Navigator.pop(context);
                    _showPickOptions(context);
                  },
                ),
              if (hasPhoto)
                ListTile(
                  leading: const Icon(Icons.delete),
                  title: const Text("Delete Photo"),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteProfilePhoto(context);
                  },
                ),
              if (!hasPhoto) ...[
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text("Take Photo"),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo),
                  title: const Text("Choose from Gallery"),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showPickOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Take Photo"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Choose from Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _imageFile = File(picked.path));
      }
    } catch (e) {
      _showSnackBar("Image pick error: $e", context);
    }
  }

  void _showSnackBar(String message, context) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(
            color: Colors.black, // border color
            width: 3, // thickness
          ),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Icon(icon, color: Colors.black),
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
