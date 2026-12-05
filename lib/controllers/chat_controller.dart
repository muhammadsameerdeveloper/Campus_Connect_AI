import 'dart:async';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final messageController = TextEditingController();

  final isLoading = true.obs;
  final isSending = false.obs;

  final chatId = ''.obs;
  final ownerName = 'Campus Student'.obs;
  final itemTitle = ''.obs;

  DocumentReference<Map<String, dynamic>>? chatRef;

  String ownerUid = '';
  String itemId = '';
  String itemDocId = '';

  String get currentUid => _auth.currentUser?.uid ?? '';

  String get currentUserName {
    final user = _auth.currentUser;

    if (user == null) return 'Student';

    if (user.displayName?.trim().isNotEmpty == true) {
      return user.displayName!.trim();
    }

    return user.email?.split('@').first ?? 'Student';
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> get messagesStream {
    if (chatRef == null) {
      return const Stream.empty();
    }

    return chatRef!
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  @override
  void onInit() {
    super.onInit();
    initializeChat();
  }

  Future<void> initializeChat() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        isLoading.value = false;
        Get.snackbar(
          'Login Required',
          'Please login first.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      final arguments = Get.arguments;

      if (arguments is! Map) {
        isLoading.value = false;
        return;
      }

      ownerUid = arguments['ownerUid']?.toString() ?? '';
      itemId = arguments['itemId']?.toString() ?? '';
      itemDocId = arguments['itemDocId']?.toString() ?? '';

      ownerName.value = arguments['ownerName']?.toString() ?? 'Campus Student';

      itemTitle.value =
          arguments['itemTitle']?.toString() ?? 'Lost & Found Item';

      if (ownerUid.isEmpty || itemDocId.isEmpty || itemId.isEmpty) {
        isLoading.value = false;

        Get.snackbar(
          'Error',
          'Chat information is incomplete.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      if (user.uid == ownerUid) {
        isLoading.value = false;
        return;
      }

      // Check whether a chat already exists for this item.
      final existingChats = await _firestore
          .collection('chats')
          .where('participants', arrayContains: user.uid)
          .where('itemDocId', isEqualTo: itemDocId)
          .get();

      for (final doc in existingChats.docs) {
        final data = doc.data();
        final participants = List<String>.from(data['participants'] ?? []);

        if (participants.contains(ownerUid) &&
            participants.contains(user.uid)) {
          chatRef = doc.reference;
          chatId.value = doc.id;
          break;
        }
      }

      // Create a new chat if one does not exist.
      if (chatRef == null) {
        final participants = [user.uid, ownerUid]..sort();

        final docRef = _firestore.collection('chats').doc();

        await docRef.set({
          'participants': participants,
          'participantNames': {
            user.uid: currentUserName,
            ownerUid: ownerName.value,
          },
          'ownerUid': ownerUid,
          'itemDocId': itemDocId,
          'itemId': itemId,
          'itemTitle': itemTitle.value,
          'lastMessage': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': '',
          'createdAt': FieldValue.serverTimestamp(),
        });

        chatRef = docRef;
        chatId.value = docRef.id;
      }

      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;

      Get.snackbar(
        'Chat Error',
        'Chat open nahi ho saki. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty || chatRef == null || isSending.value) {
      return;
    }

    final user = _auth.currentUser;

    if (user == null) return;

    try {
      isSending.value = true;

      await chatRef!.collection('messages').add({
        'senderId': user.uid,
        'senderName': currentUserName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await chatRef!.update({
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderId': user.uid,
      });

      messageController.clear();
    } catch (e) {
      Get.snackbar(
        'Message Error',
        'Message send nahi ho saka. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSending.value = false;
    }
  }

  @override
  void onClose() {
    messageController.dispose();
    super.onClose();
  }
}
