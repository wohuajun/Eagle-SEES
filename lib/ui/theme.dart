import 'package:flutter/material.dart';

/// 设计令牌：对齐 `app界面/index.html` 原型的 iOS 风格浅色主题。
class AppColors {
  static const Color bg = Color(0xFFF2F2F7);
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF0B0D12);
  static const Color ink2 = Color(0xFF5B6472);
  static const Color ink3 = Color(0xFF8A909C);
  static const Color line = Color(0x143C3C43);

  static const Color blue = Color(0xFF0A84FF);
  static const Color blueDeep = Color(0xFF0A7CFF);
  static const Color blueLight = Color(0xFF48AEFF);
  static const Color blueTint = Color(0xFFEAF3FF);

  static const Color green = Color(0xFF34C759);
  static const Color orange = Color(0xFFFF9F0A);
  static const Color red = Color(0xFFFF453A);
  static const Color yellow = Color(0xFFFFD60A);

  static const Color amberBg = Color(0xFFFFF4DD);
  static const Color amberInk = Color(0xFF8A5A00);
  static const Color redTint = Color(0xFFFFECEB);
  static const Color greenTint = Color(0xFFE8F8EC);
  static const Color fieldBg = Color(0xFFF2F2F7);
}

class AppGradients {
  static const LinearGradient blue = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.blueLight, AppColors.blueDeep],
  );

  static LinearGradient icon(String name) => switch (name) {
        'green' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4CD977), Color(0xFF23B34C)],
          ),
        'orange' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFB340), Color(0xFFFF8F0A)],
          ),
        'purple' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B7AFF), Color(0xFF5A57E8)],
          ),
        'pink' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF6584), Color(0xFFFF2E58)],
          ),
        'red' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF6259), Color(0xFFF52F25)],
          ),
        'teal' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF55C6DB), Color(0xFF1FAFB8)],
          ),
        'indigo' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B78F2), Color(0xFF4D4AD6)],
          ),
        'graphite' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8E98A8), Color(0xFF606A79)],
          ),
        _ => blue,
      };
}

class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0F0F172A),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x080F172A),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> button = [
    BoxShadow(
      color: Color(0x470A84FF),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.blue,
      surface: AppColors.card,
    ),
  );
  return base.copyWith(
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.blue,
      selectionColor: Color(0x330A84FF),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xEB111827),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    ),
  );
}

/// 顶部/底部统一文字样式。
class AppText {
  static const TextStyle eyebrow = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.3,
    color: AppColors.ink3,
    height: 1.2,
  );

  static const TextStyle pageTitle = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: AppColors.ink,
    height: 1.1,
  );

  static const TextStyle pageSub = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.ink2,
    height: 1.46,
  );

  static const TextStyle sectionLabel = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    color: AppColors.ink3,
    height: 1.2,
  );

  static const TextStyle rowTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.32,
  );

  static const TextStyle rowSub = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    color: AppColors.ink3,
    height: 1.36,
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    color: Colors.white,
  );
}
