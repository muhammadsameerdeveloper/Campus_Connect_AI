import 'dart:async';

import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LostFoundItem {
  final String id;
  final String firestoreId;
  final String title;
  final String category;
  final String location;
  final String date;
  final String type;
  final String description;
  final String ownerUid;
  final String ownerName;

  LostFoundItem({
    required this.id,
    required this.firestoreId,
    required this.title,
    required this.category,
    required this.location,
    required this.date,
    required this.type,
    required this.description,
    required this.ownerUid,
    required this.ownerName,
  });
}

class LostFoundController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _itemsSubscription;

  final selectedTab = 'Lost Items'.obs;
  final selectedCategory = 'All'.obs;
  final searchText = ''.obs;

  final isLoading = true.obs;
  final hasError = false.obs;

  final categories = [
    'All',
    'Electronics',
    'Books',
    'Accessories',
    'Documents',
    'Other',
  ];

  final items = <LostFoundItem>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadItems();
  }

  void loadItems() {
    final user = _auth.currentUser;

    if (user == null) {
      isLoading.value = false;
      hasError.value = true;
      return;
    }

    isLoading.value = true;
    hasError.value = false;

    _itemsSubscription?.cancel();

    _itemsSubscription = _firestore
        .collection('lost_found')
        .snapshots()
        .listen(
          (snapshot) {
            final docs = snapshot.docs.toList();

            docs.sort((a, b) {
              final timeA = a.data()['createdAt'];
              final timeB = b.data()['createdAt'];

              final dateA = timeA is Timestamp
                  ? timeA.toDate()
                  : DateTime(2000);

              final dateB = timeB is Timestamp
                  ? timeB.toDate()
                  : DateTime(2000);

              return dateB.compareTo(dateA);
            });

            final loadedItems = docs.map((doc) {
              final data = doc.data();

              String date = '';
              final createdAt = data['createdAt'];

              if (createdAt is Timestamp) {
                date = _formatDate(createdAt.toDate());
              } else {
                date = data['date']?.toString() ?? '';
              }

              return LostFoundItem(
                id: data['itemId']?.toString() ?? doc.id,

                // Actual Firestore document ID
                firestoreId: doc.id,

                title: data['title']?.toString() ?? '',
                category: data['category']?.toString() ?? 'Other',
                location: data['location']?.toString() ?? '',
                date: date,
                type: data['type']?.toString() ?? 'Lost',
                description: data['description']?.toString() ?? '',
                ownerUid: data['uid']?.toString() ?? '',

                // Owner name for chat
                ownerName: data['ownerName']?.toString() ?? 'Campus Student',
              );
            }).toList();

            items.assignAll(loadedItems);
            isLoading.value = false;
            hasError.value = false;
          },
          onError: (error) {
            isLoading.value = false;
            hasError.value = true;

            Get.snackbar(
              'Loading Error',
              'Lost & Found items load nahi ho sake.',
              snackPosition: SnackPosition.BOTTOM,
            );
          },
        );
  }

  String _formatDate(DateTime date) {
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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  List<LostFoundItem> get filteredItems {
    final query = searchText.value.trim().toLowerCase();

    return items.where((item) {
      final matchesTab =
          selectedTab.value == 'All Items' ||
          (selectedTab.value == 'Lost Items' && item.type == 'Lost') ||
          (selectedTab.value == 'Found Items' && item.type == 'Found');

      final matchesCategory =
          selectedCategory.value == 'All' ||
          item.category == selectedCategory.value;

      final matchesSearch =
          item.title.toLowerCase().contains(query) ||
          item.location.toLowerCase().contains(query) ||
          item.id.toLowerCase().contains(query);

      return matchesTab && matchesCategory && matchesSearch;
    }).toList();
  }

  int get lostCount => items.where((item) => item.type == 'Lost').length;

  int get foundCount => items.where((item) => item.type == 'Found').length;

  void changeTab(String tab) {
    selectedTab.value = tab;
  }

  void changeCategory(String category) {
    selectedCategory.value = category;
  }

  void searchItems(String value) {
    searchText.value = value;
  }

  Future<void> addItem({
    required String title,
    required String category,
    required String location,
    required String description,
    required String type,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      Get.snackbar(
        'Login Required',
        'Please login first to report an item.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (title.trim().isEmpty ||
        location.trim().isEmpty ||
        description.trim().isEmpty) {
      Get.snackbar(
        'Missing Information',
        'Please complete all fields.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (type != 'Lost' && type != 'Found') return;

    try {
      final docRef = _firestore.collection('lost_found').doc();

      final itemId = 'LF-${docRef.id.substring(0, 8).toUpperCase()}';

      final ownerName = user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Campus Student';

      await docRef.set({
        'itemId': itemId,
        'uid': user.uid,
        'ownerName': ownerName,
        'studentEmail': user.email ?? '',
        'title': title.trim(),
        'category': category,
        'location': location.trim(),
        'description': description.trim(),
        'type': type,
        'createdAt': FieldValue.serverTimestamp(),
      });

      selectedTab.value = type == 'Lost' ? 'Lost Items' : 'Found Items';

      selectedCategory.value = 'All';

      Get.back();

      Get.snackbar(
        'Success',
        'Your ${type.toLowerCase()} item has been saved successfully!',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Item save nahi ho saka. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  void onClose() {
    _itemsSubscription?.cancel();
    super.onClose();
  }
}
