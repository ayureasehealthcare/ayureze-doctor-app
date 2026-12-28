import 'package:doctro/constant/app_string.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/videoCall/video_Call.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PhoneScreen extends StatefulWidget {
  final Map<String, dynamic>? additionalData;
  PhoneScreen(this.additionalData);

  @override
  _PhoneScreenState createState() => _PhoneScreenState(additionalData);
}

class _PhoneScreenState extends State<PhoneScreen> {
  Map<String, dynamic>? additionalData;

  _PhoneScreenState(this.additionalData);

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        height: height * 1,
        width: width * 1,
        child: Stack(
          children: [
            Container(
                decoration: new BoxDecoration(
              image: new DecorationImage(
                fit: BoxFit.cover,
                colorFilter: new ColorFilter.mode(
                    Colors.black.withOpacity(0.6), BlendMode.darken),
                image: AssetImage(
                  "assets/images/confident-doctor-half.png",
                ),
              ),
            )),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  margin: EdgeInsets.only(top: height * 0.1),
                  child: Column(
                    children: [
                      Container(
                          child: SvgPicture.asset("assets/icons/appLogo.svg",
                              width: 90)),
                      SizedBox(height: 50),
                      Text(
                        "${additionalData!['name']}",
                        textAlign: TextAlign.center,
                        style: Clay.heading(30, color: Colors.white),
                      ),
                      Text(
                        getTranslated(context, AppString.callingYouViaVideoCall)
                            .toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, color: colorWhite),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 80),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _callAction(
                          label: tr(context, 'vc_decline', 'Decline call'),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => VideoCall(
                                      callEnd: true,
                                      id: additionalData!["id"],
                                    ),
                                  ),
                                );

                                setState(() {});
                              });
                            },
                            customBorder: const CircleBorder(),
                            child: _CallDisc(
                                icon: AppIcons.callEnd,
                                colors: [
                                  AppLook.adapt(const Color(0xFFE0645C)),
                                  AppLook.adapt(const Color(0xFFC2413A))
                                ],
                                edge: AppLook.adapt(const Color(0xFF8A2C26))),
                          )),
                      _callAction(
                          label: tr(context, 'vc_accept', 'Accept call'),
                          child: InkWell(
                            onTap: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => VideoCall(
                                          callEnd: false,
                                          id: additionalData!["id"],
                                        )),
                              );
                            },
                            customBorder: const CircleBorder(),
                            child: const _CallDisc(
                                icon: AppIcons.videocam,
                                colors: [Clay.green1, Clay.green2],
                                edge: Clay.edge),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A call button as one labelled control for screen readers, with a
/// tooltip on long press.
Widget _callAction({required String label, required Widget child}) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(message: label, child: child),
    );

/// A round raised call button (decline red, answer green).
class _CallDisc extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  final Color edge;
  const _CallDisc(
      {required this.icon, required this.colors, required this.edge});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors),
        boxShadow: [
          BoxShadow(color: edge, offset: const Offset(0, 4)),
          BoxShadow(
              color: edge.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 8)),
        ],
      ),
      child: AppIcon(icon, color: Colors.white, size: 32),
    );
  }
}
