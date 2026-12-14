import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';

/// Banner pesan status (error atau sukses) pada kartu autentikasi.
class AuthFeedbackBanner extends StatelessWidget {
  const AuthFeedbackBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        isError ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4);
    final borderColor =
        isError ? const Color(0xFFFECACA) : const Color(0xFFBBF7D0);
    final textColor = isError ? AppTheme.errorColor : AppTheme.successColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 12.5,
          height: 1.4,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
