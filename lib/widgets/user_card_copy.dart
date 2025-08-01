import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/core/utils/animation_utils.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserCard extends StatefulWidget {
  final Map<String, dynamic> user;

  const UserCard({super.key, required this.user});

  @override
  State<UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<UserCard> {
  late final Map<String, dynamic> user;
  late final Map<String, dynamic> biodata;
  String? imageUrl;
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
      return Row(
        key: const ValueKey("accept-decline"),
        children: [
          FloatingActionButton.small(
            heroTag: 'accept-${user['id']}',
            backgroundColor: Colors.greenAccent,
            onPressed: () {
              respondToConnectionRequest("accepted");
            },
            child: const Icon(Icons.check, color: Colors.white),
          ),
          const SizedBox(width: 8),
          FloatingActionButton.small(
            heroTag: 'decline-${user['id']}',
            backgroundColor: Colors.red,

            onPressed: () {
              respondToConnectionRequest("rejected");
            },
            child: const Icon(Icons.close, color: Colors.white),
          ),
        ],
      );
    } else if (requestAcceptedRejected == "accepted") {
      return FloatingActionButton.small(
        key: const ValueKey("chat"),
        heroTag: 'chat-${user['id']}',
        backgroundColor: Colors.purpleAccent,
        onPressed: () {
          showSnackBar("chat", context);
        },
        child: const Icon(Icons.chat, color: Colors.white),
      );
    } else if (!isRequestSent) {
      return FloatingActionButton.small(
        key: const ValueKey("connect"),
        heroTag: 'connect-${user['id']}',
        backgroundColor: Colors.redAccent, // Make button background white
        onPressed: () {
          addConnectionRequest(context, user['id'], "Requested");
        },
        child: const Icon(
          Icons.favorite_border,
          color: Colors
              .white, // Optional: set icon color to red or any visible color
        ),
      );
    } else
      return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: cardKey,
      height: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () async {
                final result = await showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  barrierColor: Colors.black.withOpacity(0.2),
                  builder: (context) => UserInfoModal(
                    userId: user["id"],
                    username: user["name"],
                    isRequestReceive: isRequestReceive,
                    isRequestSent: isRequestSent,
                    requestAcceptedRejectedId: user["request"] != null
                        ? user["request"]["id"]
                        : "",
                    reqAcceptedRejected: requestAcceptedRejected,
                    cardKey: cardKey,
                    isLoading: false,
                  ),
                );

                // Check result when coming back
                if (result != null && result is Map<String, dynamic>) {
                  setState(() {
                    isRequestSent = result['isRequestSent'] ?? isRequestSent;
                    isRequestReceive =
                        result['isRequestReceive'] ?? isRequestReceive;
                    requestAcceptedRejected =
                        result['requestAcceptedRejected'] ??
                        requestAcceptedRejected;
                  });
                }
              },
              child: Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                elevation: 6,
                child: Stack(
                  children: [
                    // Background image
                    SizedBox(
                      width: double.infinity,
                      child: imageUrl != null
                          ? Image.network(
                              imageUrl.toString(),
                              height: double.infinity,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              },
                              errorBuilder: (context, error, _) => Container(
                                color: Colors.grey.shade300,

                                child: const Icon(Icons.broken_image, size: 60),
                              ),
                            )
                          : Container(
                              color: Colors.grey[300],
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.person,
                                size: 80,
                                color: Colors.redAccent,
                              ),
                            ),
                    ),

                    // Gradient overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withOpacity(0.6),
                            Colors.transparent,
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),

                    // User info (name and city)
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user["name"],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(
                                  color: Colors.black,
                                  offset: Offset(0, 1),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'City: ${user["city"] ?? 'N/A'}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              shadows: [
                                Shadow(
                                  color: Colors.black,
                                  offset: Offset(0, 1),
                                  blurRadius: 3,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ❤️ Heart icon after connection sent
                    if (isRequestSent)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.favorite,
                            color: Colors.redAccent,
                            size: 24,
                          ),
                        ),
                      ),

                    // 🎯 Floating buttons (Connect or Accept/Decline)
                    if (!isRequestSent)
                      Positioned(
                        bottom: 10,
                        right: 10,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          transitionBuilder: (child, animation) =>
                              SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.3, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(30),
                                ),

                                child: _buildFloatingActionButtonContent(),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
