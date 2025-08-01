import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:mobile/core/constants/constants.dart';
import 'package:mobile/core/services/user_service.dart';
import 'package:mobile/core/utils/animation_utils.dart';
import 'package:mobile/screens/chat/chat_screen.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/widgets/full_screen_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserInfoModal extends StatefulWidget {
  final String username;
  final String userId;
  final bool isRequestSent;
  final bool isRequestReceive;
  final String requestAcceptedRejectedId;
  final String? reqAcceptedRejected;
  final GlobalKey<State<StatefulWidget>> cardKey;
  final bool isLoading;

  const UserInfoModal({
    super.key,
    required this.username,
    required this.userId,
    required this.isRequestReceive,
    required this.isRequestSent,
    required this.requestAcceptedRejectedId,
    required this.reqAcceptedRejected,
    required this.cardKey,
    this.isLoading = false,
  });

  @override
  State<UserInfoModal> createState() => _UserInfoModalState();
}

class _UserInfoModalState extends State<UserInfoModal> {
  Map<String, dynamic>? user;
  bool isLoading = true;
  int currentImageIndex = 0;
  bool isRequestSent = false;
  bool isRequestReceive = false;
  String requestAcceptedRejected = "";
  String buttonText = "Connect";
  final PageController _pageController = PageController();

  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    isRequestSent = widget.isRequestSent;
    isRequestReceive = widget.isRequestReceive;
    _fetchUserDetail();
  }

  void showSnackBar(String message, BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> respondToConnectionRequest(String status) async {
    if (status.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    try {
      final response = await UserService.acceptRejectConnectionRequest(
        token: token,
        requestId: widget.requestAcceptedRejectedId,
        status: status,
      );

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 && responseBody["code"] == 2004) {
        final data = responseBody["data"];

        if (!mounted) return;

        setState(() {
          if (data["status"] == "accepted") {
            requestAcceptedRejected = status;
            isRequestReceive = false;
            isRequestSent = false;
          } else if (data["status"] == "rejected") {
            requestAcceptedRejected = status;
            isRequestReceive = false;
          }
        });

        if (mounted) {
          Navigator.pop(context, {
            'isRequestSent': isRequestSent,
            'isRequestReceive': isRequestReceive,
            'requestAcceptedRejected': requestAcceptedRejected,
          });
        }
      } else {
        if (mounted) {
          showSnackBar("Response failed: ${response.statusCode}", context);
        }
      }
    } catch (e) {
      if (mounted) {
        showSnackBar("Error: $e", context);
      }
    }
  }

  Future<dynamic> addConnectionRequest(
    BuildContext context,
    String requesterId,
    String type,
  ) async {
    if (requesterId.isEmpty) return;
    dynamic data;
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
        data = responseBody["data"];
        final status = data["status"];
        setState(() {
          isRequestSent = true;
          isRequestReceive = false;
          buttonText = status ?? "Requested";
        });

        AnimationUtils.animateCardToFavorite(
          context: context,
          sourceKey: widget.cardKey,
          targetKey: HomeScreen.favoriteIconKey,
        );

        Navigator.pop(context, {
          'isRequestSent': true,
          'isRequestReceive': false,
          'requestAcceptedRejected': '',
        });

        return data;
      }
    } catch (e) {
      showSnackBar("Connection error: $e", context);
      return null;
    }
  }

  Future<void> _fetchUserDetail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await UserService.getUserDetail(widget.userId, token);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          user = data['data'];
          isLoading = false;
        });
      } else {
        debugPrint("Failed to load user details: ${response.body}");
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching user details: $e");
      setState(() => isLoading = false);
    }
  }

  List<String> _getAllPhotoUrls() {
    final List<String> urls = [];

    // Profile photo
    try {
      final profilePhotoJson = user?['profilePhoto'];
      if (profilePhotoJson != null) {
        final decoded = jsonDecode(profilePhotoJson);
        final path = decoded['path'];
        if (path != null) {
          urls.add(
            '${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}',
          );
        }
      }
    } catch (_) {}

    // Other photos
    final otherPhotos = user?['otherPhotos'] ?? [];
    for (var photoJson in otherPhotos) {
      try {
        final decoded = jsonDecode(photoJson);
        final path = decoded['filePath'];
        if (path != null) {
          urls.add(
            '${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${path.replaceAll("\\", "/")}',
          );
        }
      } catch (_) {}
    }

    return urls;
  }

  Widget _buildImageSlider(List<String> imageUrls) {
    if (imageUrls.isEmpty) {
      return Container(
        height: 250,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(0),
        ),
        child: const Center(
          child: Icon(Icons.person, size: 100, color: Colors.redAccent),
        ),
      );
    }

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(0),
          child: SizedBox(
            height: 250,
            width: double.infinity,
            child: PageView.builder(
              itemCount: imageUrls.length,
              onPageChanged: (index) {
                setState(() {
                  currentImageIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final imageUrl = imageUrls[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FullscreenGallery(
                          imageUrls: imageUrls,
                          initialIndex: index,
                        ),
                      ),
                    );
                  },
                  child: Hero(
                    tag: imageUrl,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image, size: 60),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (imageUrls.length > 1)
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${currentImageIndex + 1}/${imageUrls.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFloatingActionButton({
    required FaIcon icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          shape: const CircleBorder(),
          padding: const EdgeInsets.all(16),
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 4,
        ),
        child: icon,
      ),
    );
  }

  Widget _buildAboutMeCard(String? description) {
    if (description == null || description.trim().isEmpty) return SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Container(
        width: double.infinity, // Make it full-width
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.7),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade300,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "About me",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(description.trim(), style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        color: Colors.white,
        elevation: 3,
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Red top border
            Container(height: 4, color: Colors.red),
            // Card content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required dynamic value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            // color: Colors.deepPurple,
            size: 18,
          ), // smaller icon for vertical balance
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: "$label: ",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      fontSize: 13,
                    ),
                  ),
                  TextSpan(
                    text: value?.toString() ?? "N/A",
                    style: const TextStyle(color: Colors.black87, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _boolToYesNo(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is String && (value.toLowerCase() == 'true' || value == '1')) {
      return 'Yes';
    }
    return 'No';
  }

  void openChat() async {
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ChatModal(
          userId: widget.userId,
          userName: widget.username,
          userPhoto: "",
          loggedInUserPhoto: "",
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = _getAllPhotoUrls();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.95,
      minChildSize: 0.5,
      maxChildSize: 1.0,
      builder: (_, scrollController) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Material(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(top: 5, bottom: 5),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  /// ✅ Title + back button row
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            FontAwesomeIcons.angleLeft,
                            size: 16,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.username.toLowerCase(),
                            textAlign: TextAlign.start,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48), // Spacer for symmetry
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  /// ✅ Main scrollable content
                  Expanded(
                    child: Stack(
                      children: [
                        widget.isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : ListView(
                                controller: scrollController,
                                padding: EdgeInsets
                                    .zero, // ✅ no extra padding for slider
                                children: [
                                  /// ✅ FULL EDGE-TO-EDGE IMAGE SLIDER
                                  _buildImageSlider(imageUrls),

                                  const SizedBox(height: 16),

                                  if (user?['selfDescription'] != null &&
                                      user!['selfDescription']
                                          .toString()
                                          .isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: _buildAboutMeCard(
                                        user!['selfDescription'],
                                      ),
                                    ),

                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: Column(
                                      children: [
                                        _buildInfoCard("Basic Info", [
                                          _buildDetailRow(
                                            icon: Icons.cake,
                                            label: "Age",
                                            value: user?['age'],
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.location_city,
                                            label: "City",
                                            value: user?['city'] ?? "N/A",
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.location_city,
                                            label: "Living in",
                                            value: user?['country'] ?? "N/A",
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.location_city_rounded,
                                            label: "Original From",
                                            value:
                                                user?['nationality'] ?? "N/A",
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.heart_broken_outlined,
                                            label: "Interest",
                                            value: "Looking for marriage",
                                          ),
                                        ]),

                                        _buildInfoCard("Essentials", [
                                          _buildDetailRow(
                                            icon: Icons.star_outline_sharp,
                                            label: "Status",
                                            value:
                                                user?['maritalStatus'] ?? "N/A",
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.height,
                                            label: "Height",
                                            value:
                                                "${user?['height'] ?? "N/A"} ${user?['height'] != null ? "cm" : ""}",
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.line_weight,
                                            label: "Weight",
                                            value:
                                                "${user?['weight'] ?? "N/A"} ${user?['weight'] != null ? "kg" : ""}",
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.language_rounded,
                                            label: "Languages",
                                            value:
                                                user?['languagesSpoken'] ??
                                                "N/A",
                                          ),
                                        ]),

                                        _buildInfoCard("Education & Career", [
                                          _buildDetailRow(
                                            icon: Icons.cast_for_education,
                                            label: "Education",
                                            value: user?['education'],
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.work,
                                            label: "Profession",
                                            value: user?['profession'],
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.money,
                                            label: "Income",
                                            value: user?['income'],
                                          ),
                                        ]),

                                        _buildInfoCard("Family Info", [
                                          _buildDetailRow(
                                            icon: Icons.family_restroom,
                                            label: "Father",
                                            value: user?['fatherName'],
                                          ),
                                          _buildDetailRow(
                                            icon:
                                                Icons.family_restroom_outlined,
                                            label: "Mother",
                                            value: user?['motherName'],
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.people,
                                            label: "Siblings",
                                            value: user?['siblings'],
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.type_specimen,
                                            label: "Family Type",
                                            value: user?['familyType'],
                                          ),
                                        ]),

                                        _buildInfoCard("Lifestyle", [
                                          _buildDetailRow(
                                            icon: Icons.no_drinks,
                                            label: "Drinking",
                                            value: _boolToYesNo(
                                              user?['drinking'],
                                            ),
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.smoking_rooms,
                                            label: "Smoking",
                                            value: _boolToYesNo(
                                              user?['smoking'],
                                            ),
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.density_large,
                                            label: "Diet",
                                            value: user?['diet'] == ""
                                                ? "N/A"
                                                : user?['diet'],
                                          ),
                                          _buildDetailRow(
                                            icon: Icons.hourglass_bottom,
                                            label: "Hobbies",
                                            value: user?['hobbies'],
                                          ),
                                        ]),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(
                                    height:
                                        120, // ✅ Extra space so list doesn't hide behind buttons
                                  ),
                                ],
                              ),

                        /// ✅ Floating buttons pinned to bottom
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 16,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isRequestReceive) ...[
                                _buildFloatingActionButton(
                                  icon: FaIcon(
                                    FontAwesomeIcons.heartCirclePlus,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  color: Colors.pinkAccent,
                                  onPressed: () =>
                                      respondToConnectionRequest("accepted"),
                                ),

                                _buildFloatingActionButton(
                                  icon: FaIcon(
                                    FontAwesomeIcons.close,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  color: Colors.red,
                                  onPressed: () =>
                                      respondToConnectionRequest("rejected"),
                                ),
                              ] else ...[
                                if (!isRequestSent)
                                  if (widget.reqAcceptedRejected == 'accepted')
                                    _buildFloatingActionButton(
                                      icon: FaIcon(
                                        FontAwesomeIcons.comment,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      color: Colors.purpleAccent,
                                      onPressed: () {
                                        // open chat
                                      },
                                    )
                                  else
                                    _buildFloatingActionButton(
                                      icon: FaIcon(
                                        FontAwesomeIcons.heartCirclePlus,
                                        color: Colors.white,
                                        size: 18,
                                      ), // Icons.favorite,
                                      color: Colors.redAccent,
                                      onPressed: () {
                                        addConnectionRequest(
                                          context,
                                          widget.userId,
                                          "Requested",
                                        );
                                      },
                                    ),
                              ],

                              _buildFloatingActionButton(
                                icon: FaIcon(
                                  FontAwesomeIcons.angleLeft,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                color: Colors.grey.shade800,
                                onPressed: () => Navigator.of(context).pop(),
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
      },
    );
  }
}
