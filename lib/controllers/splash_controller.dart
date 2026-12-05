import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/routes/app_routes.dart';

class SplashController extends GetxController {
  @override
  void onReady() {
    super.onReady();
    checkUserLogin();
  }

  Future<void> checkUserLogin() async {
    // Splash screen delay
    await Future.delayed(const Duration(seconds: 3));

    // Check Firebase login session
    final User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      // Already logged in: Open Dashboard
      Get.offAllNamed(AppRoutes.dashboard);
    } else {
      // Not logged in: Open Onboarding
      Get.offAllNamed(AppRoutes.onboarding);
    }
  }
}
