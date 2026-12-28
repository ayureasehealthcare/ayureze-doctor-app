import 'package:doctro/helpers/home_route.dart';
import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/localization/language_model.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/main.dart';
import 'package:flutter/material.dart';

class ChangeLanguage extends StatefulWidget {
  const ChangeLanguage({Key? key}) : super(key: key);

  @override
  _ChangeLanguageState createState() => _ChangeLanguageState();
}

class _ChangeLanguageState extends State<ChangeLanguage> {
  List<Language> _languages = Language.languageList();

  int? value;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: AppIcon(
            AppIcons.back,
            color: AyurezeTheme.forestDeep,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          getTranslated(context, AppString.chang_language).toString(),
          style: TextStyle(
            color: AyurezeTheme.textPrimary,
          ),
        ),
      ),
      body: Builder(
        builder: (context) {
          return GestureDetector(
            onTap: () {
              FocusScope.of(context).requestFocus(FocusNode());
            },
            child: SingleChildScrollView(
              padding: AyurezeTheme.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHero(),
                  const SizedBox(height: 18),
                  ...(() {
                    final currentLanguageCode =
                        SharedPreferenceHelper.getString(
                            Preferences.current_language_code);
                    // Phase R1: the server's languages, plus the doctor's own.
                    _languages = Language.offered(keep: currentLanguageCode);
                    value = currentLanguageCode == 'N_A'
                        ? 0
                        : _languages.indexWhere(
                            (lang) => lang.languageCode == currentLanguageCode,
                          );
                    if (value == -1) {
                      value = 0;
                    }
                    return <Widget>[];
                  })(),
                  ...List.generate(_languages.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: AyurezeTheme.panelDecoration(),
                        child: RadioListTile(
                          value: index,
                          controlAffinity: ListTileControlAffinity.trailing,
                          groupValue: value,
                          activeColor: AyurezeTheme.forestDeep,
                          onChanged: (dynamic selected) async {
                            final int selectedIndex = selected as int;
                            final selectedLanguage = _languages[selectedIndex];
                            value = selectedIndex;
                            final Locale local =
                                await setLocale(selectedLanguage.languageCode);
                            if (!mounted) return;
                            setState(() {});
                            MyApp.setLocale(context, local);
                            await SharedPreferenceHelper.setString(
                              Preferences.current_language_code,
                              selectedLanguage.languageCode,
                            );
                            await SharedPreferenceHelper.setString(
                              Preferences.language_name,
                              selectedLanguage.name,
                            );
                            if (!mounted) return;
                            // The new locale rebuilds the whole app; go
                            // back to the home that is already open.
                            popToHome(context);
                          },
                          title: Text(
                            _languages[index].name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AyurezeTheme.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHero() {
    final t = DeskStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: AyurezeTheme.heroDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x29000000),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              t(DeskStrings.clChip),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t(DeskStrings.clHeadline),
            style: const TextStyle(
              fontFamily: AyurezeTheme.fontSerif,
              color: Colors.white,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(DeskStrings.clLead),
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
