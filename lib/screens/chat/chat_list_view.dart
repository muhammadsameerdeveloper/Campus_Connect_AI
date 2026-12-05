import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/routes/app_routes.dart';

class ChatListView extends StatelessWidget {
  ChatListView({super.key});

  static const Color primary = Color(0xFF2563EB);
  static const Color darkBlue = Color(0xFF17315F);
  static const Color background = Color(0xFFF6F8FC);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please login first.')));
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: darkBlue),
        title: const Text(
          'My Chats',
          style: TextStyle(color: darkBlue, fontWeight: FontWeight.w800),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('chats')
            .where('participants', arrayContains: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Chats load nahi ho sakin.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }

          final chats = snapshot.data?.docs.toList() ?? [];

          chats.sort((a, b) {
            final timeA = a.data()['lastMessageAt'];
            final timeB = b.data()['lastMessageAt'];

            final dateA = timeA is Timestamp ? timeA.toDate() : DateTime(2000);

            final dateB = timeB is Timestamp ? timeB.toDate() : DateTime(2000);

            return dateB.compareTo(dateA);
          });

          if (chats.isEmpty) {
            return _emptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = chats[index];
              final data = doc.data();

              final participants = List<String>.from(
                data['participants'] ?? [],
              );

              final otherUid = participants.firstWhere(
                (uid) => uid != user.uid,
                orElse: () => '',
              );

              final names = Map<String, dynamic>.from(
                data['participantNames'] ?? {},
              );

              final otherName = names[otherUid]?.toString() ?? 'Campus Student';

              final title =
                  data['itemTitle']?.toString() ?? 'Lost & Found Item';

              final lastMessage = data['lastMessage']?.toString() ?? '';

              final lastSenderId = data['lastSenderId']?.toString() ?? '';

              final preview = lastMessage.isEmpty
                  ? 'Start a conversation'
                  : lastSenderId == user.uid
                  ? 'You: $lastMessage'
                  : lastMessage;

              final timestamp = data['lastMessageAt'];

              final time = timestamp is Timestamp
                  ? _formatDateTime(timestamp.toDate())
                  : '';

              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Get.toNamed(
                    AppRoutes.chat,
                    arguments: {
                      'ownerUid': otherUid,
                      'ownerName': otherName,
                      'itemId': data['itemId']?.toString() ?? '',
                      'itemDocId': data['itemDocId']?.toString() ?? '',
                      'itemTitle': title,
                    },
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE8EDF5)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: const Color(0xFFE5EDFF),
                        child: Text(
                          otherName.isNotEmpty
                              ? otherName[0].toUpperCase()
                              : 'S',
                          style: const TextStyle(
                            color: primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              otherName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: darkBlue,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        time,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFFE5EDFF),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(Icons.forum_outlined, color: primary, size: 45),
            ),
            const SizedBox(height: 18),
            const Text(
              'No Conversations Yet',
              style: TextStyle(
                color: darkBlue,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Contact an item owner to start your first chat.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    }

    return '${date.day}/${date.month}/${date.year}';
  }
}
