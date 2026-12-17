import 'package:flutter/material.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/osler_button.dart';

class ProfileCompleteScreen extends StatelessWidget {
  const ProfileCompleteScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              _buildSuccessAnimation(),
              const SizedBox(height: 40),
              Text(
                "Profile Complete!",
                style: TextStyle(
                  fontFamily: AyurezeTheme.fontSerif,
                  fontSize: 32,
                  fontWeight: FontWeight.w500,
                  color: AyurezeTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                "Your clinical profile and identity have been successfully verified and secured.",
                style: TextStyle(
                  fontSize: 16,
                  color: AyurezeTheme.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: OslerButton(
                  text: "Go to Dashboard",
                  customColor: AyurezeTheme.healingGreen100,
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => LoginHomeScreen()),
                      (route) => false,
                    );
                  },
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            color: AyurezeTheme.clayGreen.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AyurezeTheme.clayGreen.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: AyurezeTheme.clayGreen,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AyurezeTheme.clayGreen.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const AppIcon(
            AppIcons.check,
            color: Colors.white,
            size: 50,
          ),
        ),
      ],
    );
  }
}
