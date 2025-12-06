import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/faq_controller.dart';

class FaqView extends GetView<FaqController> {
  const FaqView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('faq'.tr()),
        centerTitle: true,
      ),
      body: Center(
        child: Text(
          'faq_is_working'.tr(),
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
