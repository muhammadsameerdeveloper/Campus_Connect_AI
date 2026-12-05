import 'dart:async';

import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintItem {
  final String id;
  final String title;
  final String category;
  final String location;
  final String date;
  final String status;
  final String description;

  ComplaintItem({
    required this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.date,
    required this.status,
    required this.description,
  });
}

class MyComplaintsController extends GetxController {
  final selectedFilter = 'All'.obs;
  final searchText = ''.obs;

  final isLoading = true.obs;
  final errorMessage = ''.obs;

  final filters = ['All', 'Pending', 'In Progress', 'Resolved'];

  final complaints = <ComplaintItem>[].obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  complaintsSubscription;

  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;

  @override
  void onInit() {
    super.onInit();
    loadComplaints();
  }

  // Load logged-in student's complaints
  void loadComplaints() {
    final user = auth.currentUser;

    if (user == null) {
      isLoading.value = false;
      errorMessage.value = 'Please login to view your complaints.';
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    complaintsSubscription?.cancel();

    complaintsSubscription = firestore
        .collection('complaints')
        .where('uid', isEqualTo: user.uid)
        .snapshots()
        .listen(
          (snapshot) {
            final documents = snapshot.docs.toList();

            // Latest complaints first
            documents.sort((a, b) {
              final dateA = a.data()['createdAt'];
              final dateB = b.data()['createdAt'];

              final timeA = dateA is Timestamp
                  ? dateA.toDate()
                  : DateTime(2000);

              final timeB = dateB is Timestamp
                  ? dateB.toDate()
                  : DateTime(2000);

              return timeB.compareTo(timeA);
            });

            complaints.value = documents.map((doc) {
              final data = doc.data();

              return ComplaintItem(
                id: doc.id,
                title: data['title']?.toString() ?? 'Untitled Complaint',
                category:
                    data['aiCategory']?.toString() ??
                    data['selectedCategory']?.toString() ??
                    'General',
                location: data['location']?.toString() ?? '',
                date: _formatDate(data['createdAt']),
                status: data['status']?.toString() ?? 'Pending',
                description: data['description']?.toString() ?? '',
              );
            }).toList();

            isLoading.value = false;
            errorMessage.value = '';
          },
          onError: (error) {
            isLoading.value = false;
            errorMessage.value = 'Unable to load complaints. Please try again.';
          },
        );
  }

  // Format Firestore date
  String _formatDate(dynamic value) {
    if (value is! Timestamp) {
      return 'Date unavailable';
    }

    final date = value.toDate();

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

  // Search and filter
  List<ComplaintItem> get filteredComplaints {
    return complaints.where((complaint) {
      final matchesFilter =
          selectedFilter.value == 'All' ||
          complaint.status == selectedFilter.value;

      final query = searchText.value.toLowerCase();

      final matchesSearch =
          complaint.title.toLowerCase().contains(query) ||
          complaint.id.toLowerCase().contains(query) ||
          complaint.category.toLowerCase().contains(query);

      return matchesFilter && matchesSearch;
    }).toList();
  }

  // Dashboard counts
  int get pendingCount => complaints.where((e) => e.status == 'Pending').length;

  int get progressCount =>
      complaints.where((e) => e.status == 'In Progress').length;

  int get resolvedCount =>
      complaints.where((e) => e.status == 'Resolved').length;

  void changeFilter(String filter) {
    selectedFilter.value = filter;
  }

  void searchComplaints(String value) {
    searchText.value = value;
  }

  @override
  void onClose() {
    complaintsSubscription?.cancel();
    super.onClose();
  }
}
