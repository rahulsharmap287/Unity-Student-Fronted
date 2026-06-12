import 'package:flutter/material.dart';

import '../Modals/community_thought_model.dart';

class ThoughtCard extends StatelessWidget {
  final CommunityThought thought;

  const ThoughtCard({super.key, required this.thought});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 12, backgroundImage: NetworkImage(thought.profilePic)),
              const SizedBox(width: 8),
              Text(thought.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text(thought.time, style: const TextStyle(color: Colors.grey, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 8),
          Text(thought.thought),
        ],
      ),
    );
  }
}
