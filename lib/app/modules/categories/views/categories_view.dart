import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import '../controllers/categories_controller.dart';

class CategoriesView extends GetView<CategoriesController> {
  // ignore: use_super_parameters
  const CategoriesView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('categories_title')),
        backgroundColor: ngoma.darkColor,
      ),
      backgroundColor: ngoma.darkColor,
      body: Obx(() => ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.categories.length,
            itemBuilder: (context, index) {
              final category = controller.categories[index];
              return Card(
                color: Colors.grey[850],
                child: ListTile(
                  title: Text(
                    TranslationHelper.getCategoryDisplayName(category),
                    style: TextStyle(color: ngoma.tertiaryColor),
                  ),
                  trailing: Obx(() => IconButton(
                        icon: Icon(
                          controller.isUserCategory(category)
                              ? Icons.check_circle
                              : Icons.add_circle_outline,
                          color: ngoma.primaryColor,
                        ),
                        onPressed: () => controller.toggleCategory(category),
                      )),
                ),
              );
            },
          )),
    );
  }
}
