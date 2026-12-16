import 'package:material_ui/material_ui.dart';

abstract final class TaskFlowColors {
  static const primary = Color(0xFF5148D8);
  static const deepPurple = Color(0xFF433ACB);
  static const background = Color(0xFFF5F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF17191D);
  static const secondaryText = Color(0xFF666B73);
  static const border = Color(0xFFBFC4CC);
  static const lowBackground = Color(0xFFE3F2E7);
  static const lowText = Color(0xFF4E8A62);
  static const mediumBackground = Color(0xFFFFF0C2);
  static const mediumText = Color(0xFF987526);
  static const high = Color(0xFFE6534D);
  static const googleBlue = Color(0xFF4285F4);
  static const cardShadow = Color(0x1A20242B);
  static const pendingBackground = Color(0xFFFFE7C2);
  static const pendingText = Color(0xFF96651B);
  static const completedBackground = Color(0xFFE3F2E7);
  static const completedText = Color(0xFF4E8A62);
}

abstract final class TaskFlowSpacing {
  static const pageHorizontal = 20.0;
  static const sectionGap = 18.0;
  static const smallGap = 8.0;
  static const fieldRadius = 8.0;
  static const cardRadius = 10.0;
  static const badgeRadius = 14.0;
  static const filterRadius = 18.0;
  static const appBarElevation = 1.0;
  static const cardElevation = 1.5;
  static const fieldContentHorizontal = 14.0;
  static const fieldContentVertical = 13.0;
}

abstract final class TaskFlowTypography {
  static const appBarTitle = 20.0;
  static const brandTitle = 25.0;
  static const authSubtitle = 14.0;
  static const formTitle = 23.0;
  static const formLabel = 13.0;
  static const cardTitle = 14.0;
  static const smallLabel = 12.0;
  static const badgeLabel = 11.0;
  static const taskDetailsTitle = 22.0;
  static const taskDetailsBody = 15.0;
  static const taskDetailsMeta = 14.0;
}

abstract final class TaskFlowTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: TaskFlowColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: TaskFlowColors.primary,
      primary: TaskFlowColors.primary,
      surface: TaskFlowColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: TaskFlowColors.primary,
      foregroundColor: Colors.white,
      elevation: TaskFlowSpacing.appBarElevation,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: TaskFlowTypography.appBarTitle,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TaskFlowColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: TaskFlowSpacing.fieldContentHorizontal,
        vertical: TaskFlowSpacing.fieldContentVertical,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TaskFlowSpacing.fieldRadius),
        borderSide: const BorderSide(color: TaskFlowColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TaskFlowSpacing.fieldRadius),
        borderSide: const BorderSide(color: TaskFlowColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TaskFlowSpacing.fieldRadius),
        borderSide: const BorderSide(color: TaskFlowColors.primary, width: 1.4),
      ),
    ),
  );
}
