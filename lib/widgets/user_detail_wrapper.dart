import 'package:flutter/material.dart';

class UserDetailModalWrapper extends StatelessWidget {
  final Widget child;

  const UserDetailModalWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        if (details.primaryDelta != null && details.primaryDelta! > 15) {
          Navigator.pop(context);
        }
      },
      child: Column(
        children: [
          // ✅ Drag Handle
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // ✅ Expanded UserDetailScreen
          Expanded(child: child),
        ],
      ),
    );
  }
}
