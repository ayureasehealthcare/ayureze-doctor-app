import 'package:flutter/material.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/osler_button.dart';

class RegistrationSuccessScreen extends StatelessWidget {
  final String doctorName;
  final String doctorId;
  final String email;
  final String? subtitle;
  final VoidCallback? onContinue;

  const RegistrationSuccessScreen({
    Key? key,
    required this.doctorName,
    required this.doctorId,
    required this.email,
    this.subtitle,
    this.onContinue,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            children: [
              const Spacer(flex: 2),
              _buildSuccessIcon(),
              const SizedBox(height: 40),
              Text(
                "Welcome, Dr. $doctorName!",
                style: TextStyle(
                  fontFamily: AyurezeTheme.fontSerif,
                  fontSize: 32,
                  fontWeight: FontWeight.w500,
                  color: AyurezeTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                subtitle ??
                    "Your professional account has been successfully created and secured.",
                style: TextStyle(
                  fontSize: 16,
                  color: AyurezeTheme.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              _buildDetailCard(),
              const Spacer(flex: 3),
              _buildContinueButton(context),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessIcon() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: AyurezeTheme.clayGreen.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            color: AyurezeTheme.clayGreen,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AyurezeTheme.clayGreen.withOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const AppIcon(
            AppIcons.check,
            color: Colors.white,
            size: 40,
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AyurezeTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AyurezeTheme.border),
      ),
      child: Column(
        children: [
          _buildDetailRow("YOUR DOCTOR ID", doctorId, isPrimary: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          _buildDetailRow("FULL NAME", doctorName),
          const SizedBox(height: 12),
          _buildDetailRow("EMAIL ADDRESS", email),
          const SizedBox(height: 12),
          _buildDetailRow("STATUS", "Verification Pending", isStatus: true),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value,
      {bool isPrimary = false, bool isStatus = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AyurezeTheme.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: isPrimary ? 18 : 14,
              fontWeight:
                  isPrimary || isStatus ? FontWeight.bold : FontWeight.w600,
              color: isStatus
                  ? AyurezeTheme.caringViolet50
                  : (isPrimary
                      ? AyurezeTheme.healingGreen100
                      : AyurezeTheme.textPrimary),
            ),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildContinueButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: OslerButton(
        text: "Continue",
        customColor: AyurezeTheme.healingGreen100,
        onPressed: onContinue ??
            () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => LoginHomeScreen()),
                (route) => false,
              );
            },
      ),
    );
  }
}
