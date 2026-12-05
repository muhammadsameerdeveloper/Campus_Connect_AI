import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintController extends GetxController {
  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final locationController = TextEditingController();
  final descriptionController = TextEditingController();

  final selectedCategory = 'Maintenance'.obs;
  final isAnalyzing = false.obs;
  final isSubmitting = false.obs;

  final aiCategory = ''.obs;
  final aiPriority = ''.obs;
  final aiDepartment = ''.obs;
  final aiSummary = ''.obs;

  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;

  final List<String> categories = [
    'Maintenance',
    'Electrical',
    'Cleanliness',
    'Internet',
    'Classroom',
    'Other',
  ];

  String? validateField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  // AI Complaint Analyzer (Demo)
  Future<void> analyzeComplaint() async {
    final description = descriptionController.text.trim();

    if (description.isEmpty) {
      Get.snackbar(
        'Description Required',
        'Please describe your complaint first.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isAnalyzing.value = true;

    try {
      await Future.delayed(const Duration(seconds: 2));

      final text = description.toLowerCase();

      String category = 'General';
      String priority = 'Medium';
      String department = 'Administration';
      String summary = 'General university complaint detected.';

      if (text.contains('ac') ||
          text.contains('air conditioner') ||
          text.contains('fan')) {
        category = 'Maintenance';
        priority = 'High';
        department = 'Maintenance Department';
        summary = 'Classroom cooling or ventilation issue detected.';
      } else if (text.contains('electric') ||
          text.contains('light') ||
          text.contains('power')) {
        category = 'Electrical';
        priority = 'High';
        department = 'Electrical Department';
        summary = 'Electrical problem detected.';
      } else if (text.contains('water') ||
          text.contains('leak') ||
          text.contains('pipe')) {
        category = 'Plumbing';
        priority = 'High';
        department = 'Plumbing Department';
        summary = 'Water supply or plumbing issue detected.';
      } else if (text.contains('clean') ||
          text.contains('garbage') ||
          text.contains('dirty')) {
        category = 'Cleanliness';
        priority = 'Medium';
        department = 'Cleaning Department';
        summary = 'Cleanliness issue detected.';
      } else if (text.contains('internet') ||
          text.contains('wifi') ||
          text.contains('network')) {
        category = 'Internet';
        priority = 'Medium';
        department = 'IT Department';
        summary = 'Internet or network connectivity issue detected.';
      } else if (text.contains('urgent') ||
          text.contains('danger') ||
          text.contains('emergency')) {
        category = 'Emergency';
        priority = 'Critical';
        department = 'Administration';
        summary = 'Potential urgent issue detected.';
      }

      aiCategory.value = category;
      aiPriority.value = priority;
      aiDepartment.value = department;
      aiSummary.value = summary;

      Get.snackbar(
        'AI Analysis Complete',
        'Your complaint has been analyzed successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isAnalyzing.value = false;
    }
  }

  // Submit Complaint to Firebase
  Future<void> submitComplaint() async {
    if (!formKey.currentState!.validate()) return;

    if (aiCategory.value.isEmpty) {
      Get.snackbar(
        'AI Analysis Required',
        'Please analyze your complaint before submitting.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final user = auth.currentUser;

    if (user == null) {
      Get.snackbar(
        'Login Required',
        'Please login before submitting a complaint.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isSubmitting.value = true;

    try {
      await firestore.collection('complaints').add({
        'uid': user.uid,
        'studentEmail': user.email ?? '',
        'title': titleController.text.trim(),
        'location': locationController.text.trim(),
        'description': descriptionController.text.trim(),
        'selectedCategory': selectedCategory.value,
        'aiCategory': aiCategory.value,
        'priority': aiPriority.value,
        'department': aiDepartment.value,
        'aiSummary': aiSummary.value,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      titleController.clear();
      locationController.clear();
      descriptionController.clear();

      selectedCategory.value = 'Maintenance';

      aiCategory.value = '';
      aiPriority.value = '';
      aiDepartment.value = '';
      aiSummary.value = '';

      Get.snackbar(
        'Complaint Submitted',
        'Your complaint has been saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    } on FirebaseException catch (e) {
      Get.snackbar(
        'Submission Failed',
        e.code == 'permission-denied'
            ? 'Firestore permission denied. Please check your security rules.'
            : 'Firebase error: ${e.message ?? e.code}',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Something went wrong. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.onClose();
  }
}
