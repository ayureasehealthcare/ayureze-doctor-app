import 'package:doctro/constant/desk_strings.dart';
import 'dart:async';
import 'package:doctro/widgets/app_icon.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doctro/chat/constants/firestore_constants.dart';
import 'package:doctro/chat/providers/auth_provider.dart';
import 'package:doctro/chat/providers/home_provider.dart';
import 'package:doctro/chat/utils/debouncer.dart';
import 'package:doctro/chat/utils/utilities.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../widgets/widgets.dart';
import 'pages.dart';

class HomePage extends StatefulWidget {
  HomePage({Key? key}) : super(key: key);

  @override
  State createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  HomePageState({Key? key});

  final GoogleSignIn googleSignIn = GoogleSignIn();
  final ScrollController listScrollController = ScrollController();

  late Future<SharedPreferences> prefs = SharedPreferences.getInstance();

  var lastMessage;

  int _limit = 20;
  int _limitIncrement = 20;

  bool isLoading = false;

  late AuthProvider authProvider;
  String? currentUserId;
  late HomeProvider homeProvider;
  Debouncer searchDebouncer = Debouncer(milliseconds: 300);
  StreamController<bool> btnClearController = StreamController<bool>();

  String data = '';

  @override
  void initState() {
    super.initState();

    authProvider = context.read<AuthProvider>();
    homeProvider = context.read<HomeProvider>();

    if (authProvider.getUserFirebaseId()?.isNotEmpty == true) {
      currentUserId = authProvider.getUserFirebaseId()!;
    }
  }

  @override
  void dispose() {
    super.dispose();
    btnClearController.close();
  }

  void scrollListener() {
    if (listScrollController.offset >=
            listScrollController.position.maxScrollExtent &&
        !listScrollController.position.outOfRange) {
      setState(() {
        _limit += _limitIncrement;
      });
    }
  }

  void onBackPress(bool didPop, dynamic result) {
    if (didPop) return;
    _back();
  }

  /// Back to the screen underneath (the drawer opens this over the home);
  /// a fresh home only when there is none.
  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
          MaterialPageRoute(builder: (context) => LoginHomeScreen(chat: "")));
    }
  }

  /// One stream per page size, so a rebuild doesn't resubscribe and Try
  /// again starts a fresh one.
  Stream<QuerySnapshot>? _usersStream;
  int _usersStreamLimit = 0;
  Stream<QuerySnapshot> _stream() {
    if (_usersStream == null || _usersStreamLimit != _limit) {
      _usersStreamLimit = _limit;
      _usersStream = homeProvider.getStreamFireStore(
          FirestoreConstants.pathUserCollection, _limit);
    }
    return _usersStream!;
  }

  Future<void> handleSignOut() async {
    await authProvider.handleSignOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: AppIcon(AppIcons.arrowBackIosNew, size: 20, color: Clay.ink),
            onPressed: _back),
        title: Text(
          tr(context, AppString.chats, 'Chats'),
          style: Clay.text(17, color: Clay.ink, weight: FontWeight.w700),
        ),
      ),
      body: Container(
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: onBackPress,
          child: Stack(
            children: <Widget>[
              Column(
                children: [
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _stream(),
                      builder: (BuildContext context,
                          AsyncSnapshot<QuerySnapshot> snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(20),
                              child: ClayEmptyState(
                                key: const ValueKey('chat-list-failed'),
                                icon: 'chat',
                                message: DeskStrings.of(context)(
                                    DeskStrings.chListFailed),
                                actionLabel: DeskStrings.of(context)(
                                    DeskStrings.retry),
                                onAction: () =>
                                    setState(() => _usersStream = null),
                              ),
                            ),
                          );
                        }
                        if (snapshot.hasData) {
                          if ((snapshot.data?.docs.length ?? 0) > 0) {
                            return ListView.builder(
                              padding: const EdgeInsets.all(10),
                              itemBuilder: (context, index) => buildItem(
                                  context, snapshot.data?.docs[index]),
                              itemCount: snapshot.data?.docs.length,
                              controller: listScrollController,
                            );
                          } else {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: ClayEmptyState(
                                    icon: 'chat',
                                    message: tr(context, AppString.no_user,
                                        'No users')),
                              ),
                            );
                          }
                        } else {
                          return Center(
                            child: CircularProgressIndicator(color: Clay.deep),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
              Positioned(
                child: isLoading ? LoadingView() : const SizedBox.shrink(),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget buildItem(BuildContext context, DocumentSnapshot? document) {
    if (document != null) {
      UserChat userChat = UserChat.fromDocument(document);
      if (currentUserId == null && userChat.id == currentUserId) {
        return const SizedBox.shrink();
      } else {
        return GlassCard(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          radius: 22,
          padding: const EdgeInsets.all(14),
          onTap: () {
            if (Utilities.isKeyboardShowing()) {
              Utilities.closeKeyboard(context);
            }

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatPage(
                  peerId: userChat.id,
                  peerAvatar: userChat.photoUrl,
                  peerNickname: userChat.nickname,
                  token: userChat.token,
                  isNavigate: 'chatHome',
                ),
              ),
            );
          },
          child: Row(
            children: <Widget>[
              PersonAvatar(
                  name: userChat.nickname,
                  imageUrl: userChat.photoUrl,
                  size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      userChat.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Clay.text(15.5, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      userChat.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Clay.text(13.5, color: Clay.muted),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIcons.chevronRight, color: Clay.muted),
            ],
          ),
        );
      }
    } else {
      return const SizedBox.shrink();
    }
  }
}
