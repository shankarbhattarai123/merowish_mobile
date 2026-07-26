import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme_colors.dart';

// Poppins Font Family
const String fontFamily = 'Poppins';

final header1 = GoogleFonts.poppins(
  fontSize: 20.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w700,
);

final header2 = GoogleFonts.poppins(
  fontSize: 18.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.bold,
);

final header3 = GoogleFonts.poppins(
  fontSize: 16.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w600,
);

final header4 = GoogleFonts.poppins(
  fontSize: 14.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w600,
);

final header5 = GoogleFonts.poppins(
  fontSize: 13.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w500,
);

final header6 = GoogleFonts.poppins(
  fontSize: 12.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w400,
);

final header7 = GoogleFonts.poppins(
  fontSize: 11.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w400,
);

final header8 = GoogleFonts.poppins(
  fontSize: 10.sp,
  color: ThemeColor.textPrimary,
  fontWeight: FontWeight.w400,
);

// Secondary variants
final header4sec = header4.copyWith(color: ThemeColor.textSecondary);
final header5sec = header5.copyWith(color: ThemeColor.textSecondary);
final header6sec = header6.copyWith(color: ThemeColor.textSecondary);
final header7sec = header7.copyWith(color: ThemeColor.textSecondary);

// Hint styles
final hintStyle = header6.copyWith(
  color: ThemeColor.textSecondary,
  fontWeight: FontWeight.w400,
);
