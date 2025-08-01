import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/core/utils/animation_utils.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserInstaCard extends StatefulWidget {
  final Map<String, dynamic> user;

  const UserInstaCard({super.key, required this.user});

  @override
  State<UserInstaCard> createState() => _UserInstaCardState();
}

class _UserInstaCardState extends State<UserInstaCard> {
  late final Map<String, dynamic> user;
  late final Map<String, dynamic> biodata;
  String imageUrl = "";
  bool isRequestSent = false;
  bool isRequestReceive = false;
  String? requestAcceptedRejected = '';
  String? requestAcceptedRejectedId = '';
  final GlobalKey cardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    user = widget.user;
    biodata = user['biodata'] ?? {};
    biodata['name'] = user['name'];

    // ✅ Check existing connection/request status
    final conn = user["connection"];
    if (conn != null) {
      isRequestSent = conn["status"] != "accepted" ? true : false;
    }

    final request = user["request"];
    if (request != null && request["status"] != "rejected") {
      isRequestReceive = true;
      requestAcceptedRejected = request["status"];
      requestAcceptedRejectedId = request["id"];
    }

    // ✅ Get profile image
    final photo = biodata['profilePhoto'];
    if (photo != null && photo is Map<String, dynamic>) {
      final rawPath = photo['data'];
      if (rawPath != null && rawPath is String) {
        imageUrl =
            "${ApiConstants.baseUrl.replaceAll('/api/v1', "")}/${rawPath.replaceAll("\\", "/")}";
      }
    }
  }

  void showSnackBar(String message, BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> addConnectionRequest(
    BuildContext _context,
    String requesterId,
    String type,
  ) async {
    if (requesterId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    try {
      final response = await UserService.sendConnectionRequest(
        token: token,
        requesterId: requesterId,
        type: type,
      );

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 && responseBody["code"] == 2004) {
        AnimationUtils.animateCardToFavorite(
          context: context,
          sourceKey: cardKey,
          targetKey: HomeScreen.favoriteIconKey,
        );
        setState(() {
          isRequestSent = true;
          isRequestReceive = false;
        });
      } else {
        showSnackBar("Connection failed: ${response.statusCode}", context);
      }
    } catch (e) {
      showSnackBar("Connection error: $e", context);
    }
  }

  Future<void> respondToConnectionRequest(String status) async {
    if (status.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    try {
      final response = await UserService.acceptRejectConnectionRequest(
        token: token,
        requestId: user["request"]["id"],
        status: status,
      );

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 && responseBody["code"] == 2004) {
        final data = responseBody["data"];
        setState(() {
          if (data["status"] == "accepted") {
            requestAcceptedRejected = "accepted";
            isRequestReceive = false;
            isRequestSent = false;
          } else if (data["status"] == "rejected") {
            requestAcceptedRejected = "rejected";
            isRequestReceive = false;
          }
        });
      } else {
        showSnackBar("Response failed: ${response.statusCode}", context);
      }
    } catch (e) {
      showSnackBar("Error: $e", context);
    }
  }

  Widget _buildFloatingActionButtonContent() {
    if (isRequestReceive && requestAcceptedRejected == "pending") {
      // ✅ Accept / Reject buttons
      return Row(
        key: const ValueKey("accept-decline"),
        children: [
          IconButton(
            icon: const Icon(Icons.check, color: Colors.white),
            onPressed: () => respondToConnectionRequest("accepted"),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 12),
            onPressed: () => respondToConnectionRequest("rejected"),
          ),
        ],
      );
    } else if (requestAcceptedRejected == "accepted") {
      // ✅ Chat button
      return IconButton(
        key: const ValueKey("chat"),
        icon: const Icon(Icons.chat_bubble, color: Colors.white),
        onPressed: () => showSnackBar("Open chat", context),
      );
    } else if (!isRequestSent) {
      // ✅ Instagram-like Follow/Connect button
      return GestureDetector(
        onTap: () => addConnectionRequest(context, user['id'], "Requested"),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.pinkAccent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            "Connect",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double cardHeight = user["index"].isEven ? 200 : 280;

    return GestureDetector(
      onTap: () {
        // Open user detail modal
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UserInfoModal(
              username: user["name"],
              userId: user["id"],
              isRequestSent: true,
              isRequestReceive: false,
              requestAcceptedRejectedId: '',
              reqAcceptedRejected: 'accepted',
              cardKey: GlobalKey(),
            ),
          ),
        );
      },
      child: Hero(
        tag: user["id"], // for smooth transition
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              /// User photo
              AnimatedOpacity(
                duration: const Duration(milliseconds: 400),
                opacity: 1,
                child: Image.network(
                  imageUrl,
                  height: cardHeight,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: cardHeight,
                      color: Colors.grey[200],
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                  errorBuilder: (_, __, ___) => Container(
                    height: cardHeight,
                    color: Colors.grey[300],
                    child: const Icon(Icons.broken_image, size: 40),
                  ),
                ),
              ),

              /// Gradient overlay
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.05),
                        Colors.black.withOpacity(0.3),
                      ],
                    ),
                  ),
                ),
              ),

              /// User info at bottom
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user["name"],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(
                            offset: Offset(1, 1),
                            blurRadius: 4,
                            color: Colors.black54,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      "${user["age"]} • ${user["city"]}",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              /// Favorite ❤️ icon pinned top-right
              const Positioned(
                top: 8,
                right: 8,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white70,
                  child: Icon(Icons.favorite, color: Colors.red, size: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
