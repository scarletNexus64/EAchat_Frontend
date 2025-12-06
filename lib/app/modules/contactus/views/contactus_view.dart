import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/contactus_controller.dart';

class ContactusView extends GetView<ContactusController> {
  const ContactusView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('contact_us'.tr()),
        centerTitle: true,
      ),
      body: Center(
        child: Text(
          'contact_us_is_working'.tr(),
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
