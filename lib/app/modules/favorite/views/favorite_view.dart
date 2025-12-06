import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/favorite_controller.dart';

class FavoriteView extends GetView<FavoriteController> {
  const FavoriteView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('favorites'.tr()),
        centerTitle: true,
      ),
      body: Center(
        child: Text(
          'favorites_is_working'.tr(),
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
