import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../controllers/lost_found_controller.dart';
import 'package:studentapp/utils/routes/app_routes.dart';

class ItemDetailsView extends StatelessWidget {
  const ItemDetailsView({super.key});

  static const Color primary = Color(0xFF2563EB);
  static const Color darkBlue = Color(0xFF17315F);
  static const Color background = Color(0xFFF6F8FC);

  @override
  Widget build(BuildContext context) {
    final LostFoundItem item = Get.arguments as LostFoundItem;

    final bool isLost = item.type == 'Lost';
    final Color statusColor = isLost
        ? const Color(0xFFE58A24)
        : const Color(0xFF16A36A);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Item Details',
          style: TextStyle(color: darkBlue, fontWeight: FontWeight.w800),
        ),
        iconTheme: const IconThemeData(color: darkBlue),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 220,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5EDFF),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      isLost
                          ? Icons.search_off_rounded
                          : Icons.inventory_2_rounded,
                      color: primary,
                      size: 85,
                    ),
                  ),

                  const SizedBox(height: 22),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: darkBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.type,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Item Information',
                    style: TextStyle(
                      fontSize: 18,
                      color: darkBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 14),

                  _detailCard(Icons.tag_rounded, 'Item ID', item.id),

                  _detailCard(
                    Icons.category_outlined,
                    'Category',
                    item.category,
                  ),

                  _detailCard(
                    Icons.location_on_outlined,
                    'Location',
                    item.location,
                  ),

                  _detailCard(Icons.calendar_today_outlined, 'Date', item.date),

                  const SizedBox(height: 20),

                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 18,
                      color: darkBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFFE8EDF5)),
                    ),
                    child: Text(
                      item.description,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final currentUser = FirebaseAuth.instance.currentUser;

                        if (currentUser == null) {
                          Get.snackbar(
                            'Login Required',
                            'Please login first.',
                            snackPosition: SnackPosition.BOTTOM,
                          );
                          return;
                        }

                        if (item.ownerUid.isEmpty || item.firestoreId.isEmpty) {
                          Get.snackbar(
                            'Unavailable',
                            'Owner information is not available.',
                            snackPosition: SnackPosition.BOTTOM,
                          );
                          return;
                        }

                        if (currentUser.uid == item.ownerUid) {
                          Get.snackbar(
                            'Your Item',
                            'You cannot contact yourself.',
                            snackPosition: SnackPosition.BOTTOM,
                          );
                          return;
                        }

                        Get.toNamed(
                          AppRoutes.chat,
                          arguments: {
                            'ownerUid': item.ownerUid,
                            'ownerName': item.ownerName,
                            'itemId': item.id,
                            'itemDocId': item.firestoreId,
                            'itemTitle': item.title,
                          },
                        );
                      },
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text(
                        'Contact Owner',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailCard(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: primary, size: 23),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: darkBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
