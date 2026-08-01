import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  Future<bool> ensureStorage() async {
    if (!Platform.isAndroid) return true;

    final photos = await Permission.photos.request();
    final videos = await Permission.videos.request();
    if (photos.isGranted || videos.isGranted) return true;

    final storage = await Permission.storage.request();
    if (storage.isGranted) return true;

    final manage = await Permission.manageExternalStorage.request();
    return manage.isGranted;
  }
}
