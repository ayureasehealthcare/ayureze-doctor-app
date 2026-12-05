import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';

import '../constants/colors.dart';

class LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      child: Center(
        child: CircularProgressIndicator(
          color: ColorConstants.themeColor,
        ),
      ),
      color: AppLook.card.withOpacity(0.8),
    );
  }
}
