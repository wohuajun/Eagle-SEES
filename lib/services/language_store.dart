import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../ui/i18n.dart';

/// 记住用户上次选择的界面语言：保存到应用私有目录，下次启动时自动恢复。
class LanguageStore {
  static const String fileName = 'ui_language.txt';

  /// 测试时可替换为临时目录。
  static Future<Directory> Function()? directoryProvider;

  static Future<Directory> _directory() async =>
      (directoryProvider ?? getApplicationSupportDirectory)();

  static Future<String?> load() async {
    try {
      final dir = await _directory();
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      if (!await file.exists()) return null;
      final code = (await file.readAsString()).trim();
      return kAppLanguages.any((l) => l.code == code) ? code : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String code) async {
    try {
      if (!kAppLanguages.any((l) => l.code == code)) return;
      final dir = await _directory();
      if (!await dir.exists()) await dir.create(recursive: true);
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsString(code);
    } catch (_) {
      // 持久化失败不影响当前语言切换
    }
  }
}
