import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:eachat/app/modules/explorer/views/explorer_view.dart';
import 'package:eachat/app/modules/index/views/home_view.dart';
import 'package:eachat/app/modules/messages/views/messages_view.dart';
import 'package:eachat/app/modules/cart/views/cart_view.dart';
// import 'package:eachat/app/modules/map/views/map_view.dart'; // Commenté car remplacé par Cart
import 'package:eachat/app/modules/profile/views/profile_view.dart';
import 'package:eachat/app/modules/offline/views/offline_view.dart';

import '../controllers/main_controller.dart';

class MainView extends GetView<MainController> {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() => controller.isOffline.value
          ? const OfflineView()
          : IndexedStack(
              index: controller.currentIndex.value,
              children: [
                HomeView(),           // Index 0: Accueil
                ExplorerView(),       // Index 1: Catégories (ex-Explorer)
                MessagesView(),       // Index 2: Messagerie (ex-Post articles)
                CartView(),           // Index 3: Panier (ex-Map)
                ProfileView(),        // Index 4: Profil
              ],
            )),
    );
  }
}
