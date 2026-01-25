import 'package:flutter/material.dart';

class ReviewSkeleton extends StatelessWidget {
  const ReviewSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(backgroundColor: Colors.grey.shade300),
            const SizedBox(width: 12),
            Expanded(child: Container(height: 14, color: Colors.grey.shade300)),
          ]),
          const SizedBox(height: 12),
          Container(height: 12, color: Colors.grey.shade300),
          const SizedBox(height: 8),
          Container(
              height: 12, width: double.infinity, color: Colors.grey.shade300),
        ]),
      ),
    );
  }
}
