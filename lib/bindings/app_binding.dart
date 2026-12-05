import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/my_complaints_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<AuthController>(AuthController(), permanent: true);

    Get.lazyPut<MyComplaintsController>(
      () => MyComplaintsController(),
      fenix: true,
    );
  }
}
