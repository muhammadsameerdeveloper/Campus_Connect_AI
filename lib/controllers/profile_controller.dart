import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final departmentController = TextEditingController();
  final studentIdController = TextEditingController();

  final name = ''.obs;
  final email = ''.obs;
  final department = ''.obs;
  final studentId = ''.obs;

  final isLoading = false.obs;
  final isSaving = false.obs;
  final isNotificationsEnabled = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  // Load Real Student Data from Firestore
  Future<void> loadProfile() async {
    try {
      isLoading.value = true;

      final User? user = _auth.currentUser;

      if (user == null) {
        Get.snackbar(
          'Login Required',
          'Please login to view your profile.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      final doc = await _firestore.collection('students').doc(user.uid).get();

      if (!doc.exists) {
        Get.snackbar(
          'Profile Not Found',
          'Student profile data was not found in Firebase.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      final data = doc.data() ?? {};

      name.value = data['name'] ?? user.displayName ?? '';
      email.value = data['email'] ?? user.email ?? '';
      department.value = data['department'] ?? '';
      studentId.value = data['studentId'] ?? '';

      nameController.text = name.value;
      emailController.text = email.value;
      departmentController.text = department.value;
      studentIdController.text = studentId.value;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Unable to load profile. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Save Updated Profile to Firestore
  Future<void> saveProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      Get.snackbar(
        'Login Required',
        'Please login again.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        departmentController.text.trim().isEmpty) {
      Get.snackbar(
        'Required',
        'Name, email and department cannot be empty.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isSaving.value = true;

      final updatedName = nameController.text.trim();
      final updatedEmail = emailController.text.trim();
      final updatedDepartment = departmentController.text.trim();
      final updatedStudentId = studentIdController.text.trim();

      await _firestore.collection('students').doc(user.uid).update({
        'name': updatedName,
        'email': updatedEmail,
        'department': updatedDepartment,
        'studentId': updatedStudentId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update Firebase Auth display name
      await user.updateDisplayName(updatedName);

      name.value = updatedName;
      email.value = updatedEmail;
      department.value = updatedDepartment;
      studentId.value = updatedStudentId;

      Get.back();

      Get.snackbar(
        'Profile Updated',
        'Your profile has been updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Update Failed',
        'Unable to update profile. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSaving.value = false;
    }
  }

  // Notifications
  void toggleNotifications(bool value) {
    isNotificationsEnabled.value = value;
  }

  // Firebase Logout
  void logout() {
    Get.defaultDialog(
      title: 'Logout',
      middleText: 'Are you sure you want to logout?',
      textCancel: 'Cancel',
      textConfirm: 'Logout',
      confirmTextColor: Colors.white,
      buttonColor: const Color(0xFF2563EB),
      onConfirm: () async {
        Get.back();

        try {
          await _auth.signOut();
          Get.offAllNamed('/login');
        } catch (e) {
          Get.snackbar(
            'Logout Failed',
            'Something went wrong. Please try again.',
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      },
    );
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    departmentController.dispose();
    studentIdController.dispose();

    super.onClose();
  }
}
