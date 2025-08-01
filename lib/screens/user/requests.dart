import 'package:flutter/material.dart';
import 'package:mobile/screens/user/user_info.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shimmer/shimmer.dart';

class FavoriteTab extends StatefulWidget {
  const FavoriteTab({super.key});

  @override
  State<FavoriteTab> createState() => _FavoriteTabState();
}

class _FavoriteTabState extends State<FavoriteTab>
    with SingleTickerProviderStateMixin {
  List<User> favoriteUsers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() => isLoading = true);

    await Future.delayed(const Duration(seconds: 2)); // simulate API

    // Example mock data (replace with your API fetch)
    favoriteUsers = List.generate(
      10,
      (index) => User(
        id: "$index",
        name: "User $index",
        age: 22 + index,
        city: "Dubai",
        photoUrl: "https://picsum.photos/id/${index + 50}/500/800",
      ),
    );

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading ? _buildShimmerLoading() : _buildFavoritesGrid(),
    );
  }

  /// ✅ Shimmer loading like Instagram
  Widget _buildShimmerLoading() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: MasonryGridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        itemCount: 6,
        itemBuilder: (context, index) {
          return Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: index.isEven ? 200 : 280,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFavoritesGrid() {
    if (favoriteUsers.isEmpty) {
      return const Center(
        child: Text(
          "No favorites yet ❤️",
          style: TextStyle(fontSize: 18, color: Colors.grey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFavorites,
      child: MasonryGridView.count(
        crossAxisCount: 2, // Instagram explore style
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        padding: const EdgeInsets.all(8),
        itemCount: favoriteUsers.length,
        itemBuilder: (context, index) {
          final user = favoriteUsers[index];
          return _buildFavoriteCard(user, index);
        },
      ),
    );
  }

  /// ✅ Modern Instagram-style card
  Widget _buildFavoriteCard(User user, int index) {
    final double cardHeight = index.isEven ? 200 : 280;

    return GestureDetector(
      onTap: () {
        // Open user detail modal
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UserInfoModal(
              username: user.name,
              userId: user.id,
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
        tag: user.id, // for smooth transition
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              /// User photo
              AnimatedOpacity(
                duration: const Duration(milliseconds: 400),
                opacity: 1,
                child: Image.network(
                  user.photoUrl,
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
                      user.name,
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
                      "${user.age} • ${user.city}",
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

/// ✅ Mock User Model
class User {
  final String id;
  final String name;
  final int age;
  final String city;
  final String photoUrl;

  User({
    required this.id,
    required this.name,
    required this.age,
    required this.city,
    required this.photoUrl,
  });
}
