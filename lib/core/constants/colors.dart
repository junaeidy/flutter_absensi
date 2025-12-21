import 'package:flutter/material.dart';

/// AppColors - Professional color system for Student Management System
/// Designed for teachers, students, and school administrators
/// Following WCAG accessibility guidelines with high readability
class AppColors {
  // ============================================================================
  // PRIMARY COLORS
  // Main brand colors for buttons, active states, and highlights
  // ============================================================================

  /// Primary Blue - Main brand color #2563EB
  /// Usage: Primary buttons, active states, highlights, main CTAs
  static const Color primary = Color(0xff2563EB);

  /// Primary Blue Dark - #1E40AF
  /// Usage: AppBar, navigation, focused elements, hover states
  static const Color primaryDark = Color(0xff1E40AF);

  /// Primary Blue Light - #DBEAFE
  /// Usage: Background accent, selected cards, button hover background
  static const Color primaryLight = Color(0xffDBEAFE);

  // ============================================================================
  // SECONDARY COLORS
  // Status indicators and action colors
  // ============================================================================

  /// Secondary Green - Success #10B981
  /// Usage: Check-in success, approved status, positive feedback
  static const Color success = Color(0xff10B981);

  /// Secondary Orange - Warning #F59E0B
  /// Usage: Late attendance, warning states, attention needed
  static const Color warning = Color(0xffF59E0B);

  /// Secondary Red - Error #EF4444
  /// Usage: Error states, rejected, delete actions, validation errors
  static const Color error = Color(0xffEF4444);

  // ============================================================================
  // NEUTRAL COLORS
  // Backgrounds, surfaces, and text colors
  // ============================================================================

  /// Background White - #FFFFFF
  /// Usage: Main app background, card backgrounds
  static const Color white = Color(0xffFFFFFF);

  /// Surface Light Gray - #F3F4F6
  /// Usage: Card backgrounds, input field backgrounds, alternate sections
  static const Color surface = Color(0xffF3F4F6);

  /// Divider Gray - #E5E7EB
  /// Usage: Borders, dividers, separators
  static const Color divider = Color(0xffE5E7EB);

  /// Text Primary - #1F2937
  /// Usage: Main text, headings, important information
  static const Color textPrimary = Color(0xff1F2937);

  /// Text Secondary - #6B7280
  /// Usage: Secondary text, descriptions, timestamps
  static const Color textSecondary = Color(0xff6B7280);

  /// Disabled Text - #9CA3AF
  /// Usage: Disabled buttons, inactive elements
  static const Color textDisabled = Color(0xff9CA3AF);

  // ============================================================================
  // SPECIAL PURPOSE COLORS
  // Feature-specific colors
  // ============================================================================

  /// Info Blue - #3B82F6
  /// Usage: Notifications, info banners, helpful tips
  static const Color info = Color(0xff3B82F6);

  /// Attendance In - #059669
  /// Usage: Check-in button, arrival indicator
  static const Color attendanceIn = Color(0xff059669);

  /// Attendance Out - #DC2626
  /// Usage: Check-out button, departure indicator
  static const Color attendanceOut = Color(0xffDC2626);

  // ============================================================================
  // LEGACY COLORS (Backward Compatibility)
  // These are kept for existing code - consider migrating to new colors
  // ============================================================================

  /// @deprecated Use primary instead
  static const Color secondary = Color(0xff99ACE9);

  /// @deprecated Use textSecondary instead
  static const Color grey = Color(0xffA4A4A4);

  /// @deprecated Use divider instead
  static const Color light = Color(0xffD0D0D0);

  /// @deprecated Use surface instead
  static const Color lightSheet = Color(0xffF5F5F5);

  /// @deprecated Use primaryLight instead
  static const Color blueLight = Color(0xffC7D0EB);

  /// @deprecated Use textPrimary instead
  static const Color black = Color(0xff000000);

  /// @deprecated Use success instead
  static const Color green = Color(0xff50C474);

  /// @deprecated Use error instead
  static const Color red = Color(0xffF65151);

  /// @deprecated Use surface instead
  static const Color card = Color(0xffE5E5E5);

  /// @deprecated Use surface instead
  static const Color title = Color(0xffEFF0F6);

  /// @deprecated Use textDisabled instead
  static const Color disabled = Color(0xffC8D1E1);

  /// @deprecated Use textSecondary instead
  static const Color subtitle = Color(0xff7890CD);

  /// @deprecated Use divider instead
  static const Color stroke = Color(0xffDBDBDB);
}
