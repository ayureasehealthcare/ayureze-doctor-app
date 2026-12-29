import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/date_util.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/video_call_history_show_model.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/lively.dart';


class VideoCallHistory extends StatefulWidget {
  const VideoCallHistory({Key? key}) : super(key: key);

  @override
  _VideoCallHistoryState createState() => _VideoCallHistoryState();
}

class _VideoCallHistoryState extends State<VideoCallHistory> {
  bool loading = false;
  List<Data> callHistory = [];
  String duration = "";
  Future? loader;

  @override
  void initState() {
    super.initState();
    loader = callApiShowVideoCallHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: AppIcon(
            AppIcons.back,
            size: 20,
            color: AyurezeTheme.forestDeep,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          getTranslated(context, AppString.drawer_callHistory).toString(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: callApiShowVideoCallHistory,
        child: FutureBuilder(
          future: loader,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.done) {
              return callHistory.length != 0
                  ? ListView.builder(
                      itemCount: callHistory.length,
                      scrollDirection: Axis.vertical,
                      itemBuilder: (context, index) {
                        duration = callDurationLabel(
                            int.tryParse(callHistory[index].duration ?? '') ??
                                0);

                        final call = callHistory[index];
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                          child: GlassCard(
                            radius: 22,
                            livelyBlock: Lively.cycle(index),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                PersonAvatar(
                                    name: call.user?.name,
                                    imageUrl: call.user?.fullImage,
                                    size: 48),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(call.user?.name ?? '',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Clay.text(15.5,
                                              weight: FontWeight.w700)),
                                      const SizedBox(height: 4),
                                      Row(children: [
                                        AppIcon(AppIcons.videocam,
                                            size: 16, color: Clay.muted),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text("$duration",
                                              style: Clay.text(13.5,
                                                  color: Clay.muted)),
                                        ),
                                      ]),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text((call.startTime ?? '').toLowerCase(),
                                        style: Clay.text(13,
                                            color: Clay.deep,
                                            weight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    Text(
                                        DateUtil().formattedDate(
                                            DateTime.parse(call.date!)),
                                        style:
                                            Clay.text(12.5, color: Clay.muted)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: ClayEmptyState(
                            icon: 'video',
                            message: tr(context, AppString.video_calls_empty,
                                'No video calls yet.')),
                      ),
                    );
            } else {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }
          },
        ),
      ),
    );
  }

  Future<BaseModel<VideoCallHistoryShowModel>>
      callApiShowVideoCallHistory() async {
    VideoCallHistoryShowModel response;
    setState(() {
      loading = true;
    });
    try {
      callHistory.clear();
      response = await RestClient(await RetroApi().dioData(context))
          .videoCallHistoryShowRequest();
      if (response.success == true) {
        setState(
          () {
            loading = false;
            callHistory.addAll(response.data!.reversed);
          },
        );
      }
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }
}

/// "1h 0m 10s", "2m 05s" or "10s" for a call of [seconds]: the hours never
/// drop out of a call that ran over an hour.
String callDurationLabel(int seconds) {
  final d = Duration(seconds: seconds < 0 ? 0 : seconds);
  final h = d.inHours,
      m = d.inMinutes.remainder(60),
      sec = d.inSeconds.remainder(60);
  String two(int n) => n.toString().padLeft(2, '0');
  if (h > 0) return '${h}h ${m}m ${two(sec)}s';
  if (m > 0) return '${m}m ${two(sec)}s';
  return '${sec}s';
}
