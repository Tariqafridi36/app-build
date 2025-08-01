import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:mobile/core/constants/constants.dart';

class AcceptedUsersList extends StatelessWidget {
  final List<dynamic> acceptedUsers;
  final Function(Map<String, dynamic>) onUserTap;
  final bool isLoading;

  const AcceptedUsersList({
    super.key,
    required this.acceptedUsers,
    required this.onUserTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerSkeleton();
    }

    if (acceptedUsers.isEmpty) {
      return SizedBox(
        height: 94, // slightly reduced to prevent overflow
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.group_outlined, size: 32, color: Colors.grey.shade400),
              const SizedBox(height: 6),
              Text(
                "No accepted users yet",
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 94, // <- Reduced height to prevent overflow
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: acceptedUsers.length,
        itemBuilder: (context, index) {
          final user = acceptedUsers[index];
          final isOnline = user['online'];

          final photoData = user["receiverId"] != null
              ? user['receiverPhoto']
              : user['requesterPhoto'];

          final photoUrl =
              (photoData != null &&
                  photoData["data"] != null &&
                  photoData["data"].toString().isNotEmpty)
              ? '${ApiConstants.baseUrl.replaceAll("/api/v1", "")}/${photoData["data"].toString().replaceAll("\"", "/")}'
              : null;

          return GestureDetector(
            onTap: () => onUserTap(user),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 28, // slightly smaller
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: photoUrl != null
                            ? NetworkImage(photoUrl)
                            : null,
                        child: photoUrl == null
                            ? const Icon(
                                Icons.person,
                                size: 28,
                                color: Colors.grey,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOnline ? Colors.green : Colors.grey,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 66,
                    child: Text(
                      user!['receiverName'] != null
                          ? user['receiverName']
                          : user["requesterName"],
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShimmerSkeleton() {
    return SizedBox(
      height: 94,
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: 6,
          itemBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 4),
                Container(width: 40, height: 8, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
