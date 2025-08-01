import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/core/utils/animation_utils.dart';
import 'package:mobile/screens/chat/chat_screen.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class UserCard extends StatefulWidget {
  final Map<String, dynamic> user;
  final double cardHeight;

  const UserCard({super.key, required this.user, required this.cardHeight});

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

  void openChat() async {
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ChatModal(
          userId: biodata['userId'],
          userName: biodata['name'],
          userPhoto: biodata["profilePhoto"]["data"],
          loggedInUserPhoto: "",
        );
      },
    );
  }

  Widget _buildFloatingActionButtonContent() {
    if (isRequestReceive && requestAcceptedRejected == "pending") {
      return Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.check, color: Colors.white, size: 20),
                onPressed: () => respondToConnectionRequest("accepted"),
              ),
              const SizedBox(height: 4),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
                onPressed: () => respondToConnectionRequest("rejected"),
              ),
            ],
          ),
        ),
      );
    } else if (requestAcceptedRejected == "accepted") {
      return Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          icon: const Icon(
            FontAwesomeIcons.solidComment,
            color: Colors.white,
            size: 18,
          ),
          onPressed: () => openChat(),
        ),
      );
      ;
    } else if (!isRequestSent) {
      // ✅ Instagram-like Follow/Connect button
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () => addConnectionRequest(context, user['id'], "Requested"),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.pinkAccent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: FaIcon(
                FontAwesomeIcons.heartCirclePlus,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final city = user["biodata"]?["city"] ?? "Unknown";
    final age = user["biodata"]?["age"] ?? "0";
    return GestureDetector(
      key: cardKey,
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

        if (result != null && result is Map<String, dynamic>) {
          setState(() {
            isRequestSent = result['isRequestSent'] ?? isRequestSent;
            isRequestReceive = result['isRequestReceive'] ?? isRequestReceive;
            requestAcceptedRejected =
                result['requestAcceptedRejected'] ?? requestAcceptedRejected;
          });
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: imageUrl != null
                          ? Image.network(
                              imageUrl!,
                              fit: BoxFit.cover,
                              height: widget.cardHeight,
                            )
                          : Container(
                              color: Colors.grey[300],
                              height: widget.cardHeight,
                              child: const Icon(
                                Icons.person,
                                size: 60,
                                color: Colors.white,
                              ),
                            ),
                    ),
                    // Gradient
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withOpacity(0.3),
                              Colors.transparent,
                              Colors.black.withOpacity(0.4),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),

                    // ✅ Online status dot (top-left)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: user["online"] == true
                              ? Colors.green
                              : Colors.grey,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                      ),
                    ),
                    // Heart if connected
                    if (isRequestSent)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.favorite,
                            color: Colors.red,
                            size: 20,
                          ),
                        ),
                      ),
                    // Bottom Info + Connect button (Instagram-style)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Row(
                        children: [
                          // ✅ Make text flexible
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${user["name"]}, ${age ?? ''}",
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        city,
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // ✅ Wrap button in Flexible to avoid overflow
                          Flexible(
                            fit: FlexFit.loose,
                            child: _buildFloatingActionButtonContent(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
