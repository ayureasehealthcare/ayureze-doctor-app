import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/date_util.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/Notification.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  late double width;
  late double height;

  Future? loadData;

  List<NotificationData> patientNotification = [];

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      // setState: the FutureBuilder must see the future, or a failed load
      // leaves the spinner up for good.
      if (mounted)
        setState(() {
          loadData = bookNotifications();
        });
      SharedPreferenceHelper.getString(Preferences.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    return Scaffold(
      key: _scaffoldKey,
      drawer: const ModernDrawer(),
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () {
            Navigator.pop(context);
          },
          icon: AppIcon(
            AppIcons.back,
            color: AyurezeTheme.forestDeep,
            size: 20,
          ),
        ),
        title: Text(
          getTranslated(context, AppString.notification_heading).toString(),
          style: TextStyle(
            color: AyurezeTheme.textPrimary,
          ),
        ),
      ),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          Navigator.pushNamedAndRemoveUntil(
            context,
            'loginHome',
            (route) => false,
          );
        },
        child: RefreshIndicator(
          onRefresh: bookNotifications,
          color: AyurezeTheme.forestDeep,
          child: FutureBuilder(
            future: loadData,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Center(
                  child:
                      CircularProgressIndicator(color: AyurezeTheme.forestDeep),
                );
              }

              final result = snapshot.data;
              if (result is BaseModel && result.data == null) {
                return ListView(
                  padding: AyurezeTheme.screenPadding,
                  children: [
                    ClayEmptyState(
                      key: const ValueKey('notifications-load-failed'),
                      icon: 'bell',
                      message: tr(context, 'load_failed',
                          "Couldn't load. Check your internet and try again."),
                      actionLabel: tr(context, 'load_retry', 'Try again'),
                      onAction: () => setState(() {
                        loadData = bookNotifications();
                      }),
                    ),
                  ],
                );
              }
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AyurezeTheme.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(),
                    const SizedBox(height: 18),
                    if (patientNotification.isEmpty)
                      _buildEmptyState()
                    else ...[
                      ...patientNotification
                          .take(patientNotification.length > 6
                              ? 6
                              : patientNotification.length)
                          .map((item) => _buildNotificationCard(item)),
                      if (patientNotification.length >= 6) _buildViewAllCard(),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    final t = DeskStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: AyurezeTheme.heroDecoration(lively: LivelyBlock.indigo),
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
              t(DeskStrings.ntChip),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t(DeskStrings.ntHeadline),
            style: TextStyle(
              fontFamily: AyurezeTheme.fontSerif,
              color: Colors.white,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(DeskStrings.ntLead),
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

  Widget _buildNotificationCard(NotificationData item) {
    final date = DateUtil().formattedDate(DateTime.parse(item.createdAt!));
    return InkWell(
      onTap: () {
        showPolishedDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            content: Text(item.message!),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: Text(
                  getTranslated(context, AppString.schedule_ok_button)
                      .toString(),
                ),
              ),
            ],
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: AyurezeTheme.panelDecoration(),
        child: Row(
          children: [
            PersonAvatar(
                name: item.user?.name,
                imageUrl: item.user?.fullImage,
                size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.user?.name ?? "",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AyurezeTheme.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 12,
                          color: AyurezeTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if ((item.title ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.title!.trim(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.forestDeep,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    item.message ?? "",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AyurezeTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewAllCard() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, "ViewAllNotification"),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AyurezeTheme.mutedPanelDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Text(
                getTranslated(context, AppString.notification_view_all)
                    .toString(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AyurezeTheme.textPrimary,
                ),
              ),
            ),
            AppIcon(AppIcons.arrowForward, size: 20, color: Clay.deep),
            const SizedBox(width: 10),
            Text(
              "${patientNotification.length}",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AyurezeTheme.forestDeep,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ClayEmptyState(
        icon: 'bell',
        message: DeskStrings.of(context)(DeskStrings.ntEmpty));
  }

  Future<BaseModel<Notifications>> bookNotifications() async {
    Notifications response;
    try {
      patientNotification.clear();
      response =
          await RestClient(await RetroApi().dioData(context)).notifications();
      setState(() {
        patientNotification.addAll(response.data!);
      });
    } catch (error, stacktrace) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }
}
