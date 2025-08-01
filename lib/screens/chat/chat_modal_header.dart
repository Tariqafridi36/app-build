import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ConnectionHeader extends StatefulWidget {
  final String userPhoto;
  final String loggedInUserPhoto;
  final List<String> sharedInterests;
  final DateTime matchedOn;

  const ConnectionHeader({
    super.key,
    required this.userPhoto,
    required this.loggedInUserPhoto,
    required this.sharedInterests,
    required this.matchedOn,
  });

  @override
  State<ConnectionHeader> createState() => _ConnectionHeaderState();
}

class _ConnectionHeaderState extends State<ConnectionHeader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _scale = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get formattedDate {
    final now = widget.matchedOn;
    return "${now.day} ${_monthName(now.month)} ${now.year}";
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: widget.loggedInUserPhoto.isNotEmpty
                  ? NetworkImage(widget.loggedInUserPhoto)
                  : null,
              child: widget.loggedInUserPhoto.isEmpty
                  ? const Icon(Icons.person, size: 30, color: Colors.grey)
                  : null,
            ),
            const SizedBox(width: 16),
            ScaleTransition(
              scale: _scale,
              child: const Icon(
                FontAwesomeIcons.heart,
                color: Colors.pinkAccent,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: widget.userPhoto.isNotEmpty
                  ? NetworkImage(widget.userPhoto)
                  : null,
              child: widget.userPhoto.isEmpty
                  ? const Icon(Icons.person, size: 30, color: Colors.grey)
                  : null,
            ),
          ],
        ),
        // const SizedBox(height: 10),
        // Text(
        //   "Matched on $formattedDate",
        //   style: const TextStyle(
        //     fontSize: 14,
        //     color: Colors.grey,
        //     fontWeight: FontWeight.w500,
        //   ),
        // ),
        // const SizedBox(height: 6),
        // Wrap(
        //   spacing: 8,
        //   alignment: WrapAlignment.center,
        //   children: widget.sharedInterests
        //       .map(
        //         (tag) => Chip(
        //           label: Text(tag),
        //           backgroundColor: Colors.pink.shade50,
        //           labelStyle: const TextStyle(
        //             color: Colors.pinkAccent,
        //             fontSize: 12,
        //             fontWeight: FontWeight.w500,
        //           ),
        //           padding: const EdgeInsets.symmetric(horizontal: 10),
        //         ),
        //       )
        //       .toList(),
        // ),
      ],
    );
  }
}
