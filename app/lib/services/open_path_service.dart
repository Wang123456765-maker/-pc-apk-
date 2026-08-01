import 'dart:io';

import 'package:flutter/services.dart';

class OpenPathService {
  Future<String> revealOrCopy(String path) async {
    if (Platform.isWindows) {
      await Process.run('explorer', ['/select,', path]);
      return '已在资源管理器中打开';
    }
    await Clipboard.setData(ClipboardData(text: path));
    return '路径已复制：$path';
  }
}
