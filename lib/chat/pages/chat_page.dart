import 'dart:async';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'dart:io';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doctro/chat/constants/firestore_constants.dart';
import 'package:doctro/chat/models/message_chat.dart';
import 'package:doctro/chat/providers/auth_provider.dart';
import 'package:doctro/chat/providers/chat_provider.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:firebase_auth/firebase_auth.dart' as FA;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/widgets.dart';
import 'pages.dart';

class ChatPage extends StatefulWidget {
  final String peerId;
  final String peerAvatar;
  final String peerNickname;
  final String token;
  final String isNavigate;

  ChatPage(
      {Key? key,
      required this.peerId,
      required this.peerAvatar,
      required this.peerNickname,
      required this.token,
      required this.isNavigate})
      : super(key: key);

  @override
  State createState() => ChatPageState(
        peerId: peerId,
        peerAvatar: peerAvatar,
        peerNickname: peerNickname,
      );
}

class ChatPageState extends State<ChatPage> {
  final Future<SharedPreferences> _prefs = SharedPreferences.getInstance();
  late SharedPreferences prefs;

  ChatPageState(
      {Key? key,
      required this.peerId,
      required this.peerAvatar,
      required this.peerNickname});

  String peerId;
  String peerAvatar;
  String peerNickname;
  late String currentUserId;

  File? galleryImageFile;
  File? cameraImageFile;
  String imageUrlCamera = "";
  String imageUrlGallery = "";

  List<QueryDocumentSnapshot> listMessage = [];
  int _limit = 20;
  int _limitIncrement = 20;
  String groupChatId = "";

  bool isLoading = false;
  bool isShowSticker = false;

  final TextEditingController textEditingController = TextEditingController();
  final ScrollController listScrollController = ScrollController();
  final FocusNode focusNode = FocusNode();

  late ChatProvider chatProvider;
  late AuthProvider authProvider;

  void init() async {
    prefs = await _prefs;
  }

  @override
  void initState() {
    super.initState();

    init();
    chatProvider = context.read<ChatProvider>();
    authProvider = context.read<AuthProvider>();
    focusNode.addListener(onFocusChange);
    listScrollController.addListener(_scrollListener);
    readLocal();
  }

  _scrollListener() {
    if (listScrollController.offset >=
            listScrollController.position.maxScrollExtent &&
        !listScrollController.position.outOfRange &&
        _limit <= listMessage.length) {
      setState(() {
        _limit += _limitIncrement;
      });
    }
  }

  void onFocusChange() {
    if (focusNode.hasFocus) {
      setState(() {
        isShowSticker = false;
      });
    }
  }

  void readLocal() {
    currentUserId = FA.FirebaseAuth.instance.currentUser?.uid ?? "";
    if (authProvider.getUserFirebaseId()?.isNotEmpty == true) {
      currentUserId = authProvider.getUserFirebaseId()!;
    } else {}
    if (currentUserId.compareTo(peerId) > 0) {
      groupChatId = '$currentUserId-$peerId';
    } else {
      groupChatId = '$peerId-$currentUserId';
    }
    chatProvider.updateDataFirestore(
      FirestoreConstants.pathUserCollection,
      currentUserId,
      {FirestoreConstants.chattingWith: peerId},
    );
  }

  void getSticker() {
    focusNode.unfocus();
    setState(() {
      isShowSticker = !isShowSticker;
    });
  }

  void _modalBottomSheetMenu() {
    showPolishedSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            height: 150,
            width: 200,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: AyurezeTheme.surface),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 5, 0, 0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () {
                      getImageCamera();
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: MediaQuery.of(context).size.height * 0.06,
                      color: AyurezeTheme.surface,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 0, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            getTranslated(
                                    context, AppString.choose_image_camera)
                                .toString(),
                            style: Clay.text(17, color: Clay.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      getImageGallery();
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: MediaQuery.of(context).size.height * 0.06,
                      color: AyurezeTheme.surface,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 0, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            getTranslated(
                                    context, AppString.choose_image_gallery)
                                .toString(),
                            style: Clay.text(17, color: Clay.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Messages written here and not yet confirmed in Firestore, newest
  /// first: shown at the bottom of the conversation as "Sending…", or as
  /// "Not sent — tap to retry" when the write failed. Local only; the
  /// Firestore message is the same as before.
  final List<_PendingMessage> _pending = [];

  void onSendMessage(String content, int type) {
    if (content.trim().isNotEmpty) {
      textEditingController.clear();
      final message = _PendingMessage(
          content: content,
          type: type,
          timestamp: DateTime.now().millisecondsSinceEpoch.toString());
      setState(() => _pending.insert(0, message));
      _deliver(message);
      if (listScrollController.hasClients) {
        listScrollController.animateTo(0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    } else {
      OslerToast.info(
          context, tr(context, AppString.nothing_send, 'Nothing to send'));
    }
  }

  /// Writes [message] (again, after a failure: same id, so never twice).
  /// The push goes once the message is in Firestore (the server checks it
  /// is there); a failed push never interrupts the chat.
  Future<void> _deliver(_PendingMessage message) async {
    if (message.failed) setState(() => message.failed = false);
    try {
      await chatProvider.sendMessage(
          message.content, message.type, groupChatId, currentUserId, peerId,
          timestamp: message.timestamp);
    } catch (_) {
      if (mounted) setState(() => message.failed = true);
      return;
    }
    if (mounted) setState(() => _pending.remove(message));
    unawaited(chatProvider
        .sendNotification(peerId, message.type)
        .catchError((Object _) => false));
  }

  Widget _buildPending(_PendingMessage message) {
    final t = DeskStrings.of(context);
    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
      constraints: BoxConstraints(maxWidth: _bubbleMaxWidth),
      decoration: BoxDecoration(
          color: AyurezeTheme.healingGreen10,
          border: Border.all(
              color: message.failed ? AyurezeTheme.danger : Clay.mint),
          borderRadius: BorderRadius.circular(18)),
      child: message.type == TypeMessage.image
          ? AppIcon(AppIcons.image, color: Clay.deep)
          : Text(message.content, style: Clay.text(15, color: Clay.ink)),
    );
    final status = Padding(
      padding: const EdgeInsets.only(top: 4, right: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (message.failed) ...[
          AppIcon(AppIcons.error, size: 14, color: AyurezeTheme.danger),
          const SizedBox(width: 4),
        ],
        Text(
          t(message.failed ? DeskStrings.chNotSent : DeskStrings.chSending),
          style: Clay.text(12,
              color: message.failed ? AyurezeTheme.danger : Clay.muted,
              weight: message.failed ? FontWeight.w700 : FontWeight.w500),
        ),
      ]),
    );
    final column = Column(
        crossAxisAlignment: CrossAxisAlignment.end, children: [bubble, status]);
    return Padding(
      key: ValueKey('chat-pending-${message.timestamp}'),
      padding: const EdgeInsets.only(right: 10, bottom: 10),
      child: Align(
        alignment: Alignment.centerRight,
        child: message.failed
            ? Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _deliver(message),
                  child: column,
                ),
              )
            : column,
      ),
    );
  }

  double get _bubbleMaxWidth => MediaQuery.of(context).size.width * 0.72;

  /// "30 Nov 18:02"; nothing for an unreadable timestamp.
  String _messageTime(String timestamp) {
    final ms = int.tryParse(timestamp);
    if (ms == null) return '';
    return DateFormat('dd MMM kk:mm')
        .format(DateTime.fromMillisecondsSinceEpoch(ms));
  }

  Widget buildItem(int index, DocumentSnapshot? document) {
    if (document != null) {
      MessageChat messageChat = MessageChat.fromDocument(document);
      if (messageChat.idFrom == currentUserId) {
        final row = Row(
          children: <Widget>[
            messageChat.type == TypeMessage.text
                ? Container(
                    key: ValueKey('chat-own-$index'),
                    child: Text(
                      messageChat.content,
                      style: Clay.text(15, color: Clay.ink),
                    ),
                    padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
                    // Fits the text, up to most of the screen width.
                    constraints: BoxConstraints(maxWidth: _bubbleMaxWidth),
                    // The doctor's own messages: a clear mint, not a beige
                    // that disappears into the background.
                    // Lively: a mint speech bubble (no outline), its tail
                    // corner toward the doctor's side.
                    decoration: LivelyUi.on
                        ? BoxDecoration(
                            color: LivelyBlock.mint.fill,
                            borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(Lively.radiusTile),
                                topRight: Radius.circular(Lively.radiusTile),
                                bottomLeft: Radius.circular(Lively.radiusTile),
                                bottomRight: Radius.circular(6)))
                        : BoxDecoration(
                            color: AyurezeTheme.healingGreen10,
                            border: Border.all(color: Clay.mint),
                            borderRadius: BorderRadius.circular(18)),
                    margin: EdgeInsets.only(
                        bottom: isLastMessageRight(index) ? 20 : 10, right: 10),
                  )
                : messageChat.type == TypeMessage.image
                    ? Container(
                        child: OutlinedButton(
                          child: Material(
                            child: Image.network(
                              messageChat.content,
                              loadingBuilder: (BuildContext context,
                                  Widget child,
                                  ImageChunkEvent? loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  decoration: BoxDecoration(
                                    color: AyurezeTheme.surfaceMuted,
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(16),
                                    ),
                                  ),
                                  width: 200,
                                  height: 200,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: Clay.deep,
                                      value:
                                          loadingProgress.expectedTotalBytes !=
                                                      null &&
                                                  loadingProgress
                                                          .expectedTotalBytes !=
                                                      null
                                              ? loadingProgress
                                                      .cumulativeBytesLoaded /
                                                  loadingProgress
                                                      .expectedTotalBytes!
                                              : null,
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (context, object, stackTrace) {
                                return Material(
                                  child: Image.asset(
                                    'images/img_not_available.jpeg',
                                    width: 200,
                                    height: 200,
                                    fit: BoxFit.cover,
                                  ),
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(16),
                                  ),
                                  clipBehavior: Clip.hardEdge,
                                );
                              },
                              width: 200,
                              height: 200,
                              fit: BoxFit.cover,
                            ),
                            borderRadius:
                                const BorderRadius.all(Radius.circular(16)),
                            clipBehavior: Clip.hardEdge,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => FullPhotoPage(
                                  url: messageChat.content,
                                ),
                              ),
                            );
                          },
                          style: ButtonStyle(
                              padding: MaterialStateProperty.all<EdgeInsets>(
                                  const EdgeInsets.all(0))),
                        ),
                        margin: EdgeInsets.only(
                            bottom: isLastMessageRight(index) ? 20 : 10,
                            right: 10),
                      )
                    // Sticker
                    : Container(
                        child: Image.asset(
                          'images/${messageChat.content}.gif',
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                        margin: EdgeInsets.only(
                            bottom: isLastMessageRight(index) ? 20 : 10,
                            right: 10),
                      ),
          ],
          mainAxisAlignment: MainAxisAlignment.end,
        );
        if (!isLastMessageRight(index)) return row;
        // The time under the doctor's last message of a run, as for the
        // patient's.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            row,
            Padding(
              padding: const EdgeInsets.only(right: 14, bottom: 8),
              child: Text(
                _messageTime(messageChat.timestamp),
                style: TextStyle(
                    color: Clay.muted,
                    fontSize: 12,
                    fontStyle: FontStyle.italic),
              ),
            ),
          ],
        );
      } else {
        return Container(
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  isLastMessageLeft(index) && LivelyUi.on
                      // Lively: the patient's photo or initials badge (the
                      // grey person icon before).
                      ? PersonAvatar(
                          name: peerNickname, imageUrl: peerAvatar, size: 35)
                      : isLastMessageLeft(index)
                          ? Material(
                              child: Image.network(
                                peerAvatar,
                                loadingBuilder: (BuildContext context,
                                    Widget child,
                                    ImageChunkEvent? loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Center(
                                    child: CircularProgressIndicator(
                                      color: Clay.deep,
                                      value:
                                          loadingProgress.expectedTotalBytes !=
                                                      null &&
                                                  loadingProgress
                                                          .expectedTotalBytes !=
                                                      null
                                              ? loadingProgress
                                                      .cumulativeBytesLoaded /
                                                  loadingProgress
                                                      .expectedTotalBytes!
                                              : null,
                                    ),
                                  );
                                },
                                errorBuilder: (context, object, stackTrace) {
                                  return AppIcon(
                                    AppIcons.accountCircle,
                                    size: 35,
                                    color: Clay.muted,
                                  );
                                },
                                width: 35,
                                height: 35,
                                fit: BoxFit.cover,
                              ),
                              borderRadius: const BorderRadius.all(
                                Radius.circular(18),
                              ),
                              clipBehavior: Clip.hardEdge,
                            )
                          : Container(width: 35),
                  messageChat.type == TypeMessage.text
                      ? Container(
                          child: Text(
                            messageChat.content,
                            style: Clay.text(15, color: Colors.white),
                          ),
                          padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
                          constraints:
                              BoxConstraints(maxWidth: _bubbleMaxWidth),
                          // Lively: the pine speech bubble, tail toward
                          // the patient's photo.
                          decoration: BoxDecoration(
                              color: LivelyUi.on ? Lively.pine : Clay.deepFill,
                              borderRadius: LivelyUi.on
                                  ? const BorderRadius.only(
                                      topLeft:
                                          Radius.circular(Lively.radiusTile),
                                      topRight:
                                          Radius.circular(Lively.radiusTile),
                                      bottomRight:
                                          Radius.circular(Lively.radiusTile),
                                      bottomLeft: Radius.circular(6))
                                  : BorderRadius.circular(18)),
                          margin: const EdgeInsets.only(left: 10),
                        )
                      : messageChat.type == TypeMessage.image
                          ? Container(
                              child: TextButton(
                                child: Material(
                                  child: Image.network(
                                    messageChat.content,
                                    loadingBuilder: (BuildContext context,
                                        Widget child,
                                        ImageChunkEvent? loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        decoration: BoxDecoration(
                                          color: AyurezeTheme.surfaceMuted,
                                          borderRadius: BorderRadius.all(
                                            Radius.circular(16),
                                          ),
                                        ),
                                        width: 200,
                                        height: 200,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: Clay.deep,
                                            value: loadingProgress
                                                            .expectedTotalBytes !=
                                                        null &&
                                                    loadingProgress
                                                            .expectedTotalBytes !=
                                                        null
                                                ? loadingProgress
                                                        .cumulativeBytesLoaded /
                                                    loadingProgress
                                                        .expectedTotalBytes!
                                                : null,
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder:
                                        (context, object, stackTrace) =>
                                            Material(
                                      child: Image.asset(
                                        'images/img_not_available.jpeg',
                                        width: 200,
                                        height: 200,
                                        fit: BoxFit.cover,
                                      ),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(16),
                                      ),
                                      clipBehavior: Clip.hardEdge,
                                    ),
                                    width: 200,
                                    height: 200,
                                    fit: BoxFit.cover,
                                  ),
                                  borderRadius: const BorderRadius.all(
                                      Radius.circular(16)),
                                  clipBehavior: Clip.hardEdge,
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => FullPhotoPage(
                                          url: messageChat.content),
                                    ),
                                  );
                                },
                                style: ButtonStyle(
                                    padding:
                                        MaterialStateProperty.all<EdgeInsets>(
                                            const EdgeInsets.all(0))),
                              ),
                              margin: const EdgeInsets.only(left: 10),
                            )
                          : Container(
                              child: Image.asset(
                                'images/${messageChat.content}.gif',
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                              margin: EdgeInsets.only(
                                  bottom: isLastMessageRight(index) ? 20 : 10,
                                  right: 10),
                            ),
                ],
              ),
              isLastMessageLeft(index)
                  ? Container(
                      child: Text(
                        _messageTime(messageChat.timestamp),
                        style: TextStyle(
                            color: Clay.muted,
                            fontSize: 12,
                            fontStyle: FontStyle.italic),
                      ),
                      margin:
                          const EdgeInsets.only(left: 50, top: 5, bottom: 5),
                    )
                  : const SizedBox.shrink()
            ],
            crossAxisAlignment: CrossAxisAlignment.start,
          ),
          margin: const EdgeInsets.only(bottom: 10),
        );
      }
    } else {
      return const SizedBox.shrink();
    }
  }

  bool isLastMessageLeft(int index) {
    if ((index > 0 &&
            listMessage[index - 1].get(FirestoreConstants.idFrom) ==
                currentUserId) ||
        index == 0) {
      return true;
    } else {
      return false;
    }
  }

  bool isLastMessageRight(int index) {
    if ((index > 0 &&
            listMessage[index - 1].get(FirestoreConstants.idFrom) !=
                currentUserId) ||
        index == 0) {
      return true;
    } else {
      return false;
    }
  }

  void _handlePop(bool didPop, dynamic result) {
    if (didPop) return;
    _back();
  }

  void _back() {
    if (widget.isNavigate == 'chatHome') {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => LoginHomeScreen(chat: "chat")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        // Lively: the patient's photo or initials beside their name in the
        // Lively heading (flag off: the name alone, as before).
        title: LivelyUi.on
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                PersonAvatar(
                    name: peerNickname, imageUrl: peerAvatar, size: 34),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(peerNickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Lively.heading(20)),
                ),
              ])
            : Text(
                peerNickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Clay.text(17, color: Clay.ink, weight: FontWeight.w700),
              ),
        centerTitle: true,
        leading: IconButton(
          key: const ValueKey('chat-back'),
          tooltip: DeskStrings.of(context)(DeskStrings.chBack),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: _back,
          icon: AppIcon(AppIcons.arrowBackIosNew, color: Clay.ink, size: 20),
        ),
      ),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: _handlePop,
        child: SafeArea(
          top: false,
          child: Stack(
            children: <Widget>[
              Column(
                children: <Widget>[
                  buildListMessage(),
                  buildInput(),
                ],
              ),
              buildLoading()
            ],
          ),
        ),
      ),
    );
  }

  Widget buildLoading() {
    return Positioned(
      child: isLoading ? LoadingView() : const SizedBox.shrink(),
    );
  }

  /// The photo button, a text field that grows to five lines, and send. No
  /// fixed height, so large text and long messages fit.
  Widget buildInput() {
    // Lively: the shared Lively composer, the photo as its attach (+);
    // grows to five lines (flag off: as before).
    if (LivelyUi.on) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: LivelyComposer(
          key: const ValueKey('chat-composer-lively'),
          fieldKey: const ValueKey('chat-input'),
          sendKey: const ValueKey('chat-send'),
          controller: textEditingController,
          focusNode: focusNode,
          hint: tr(context, AppString.type_message, 'Type your message...'),
          textInputAction: TextInputAction.send,
          onSubmitted: (_) =>
              onSendMessage(textEditingController.text, TypeMessage.text),
          leading: LivelyComposerButton(
            glyph: LivelyGlyph.attach,
            label: tr(context, 'a11y_send_photo', 'Send a photo'),
            onTap: _modalBottomSheetMenu,
          ),
          onSend: () =>
              onSendMessage(textEditingController.text, TypeMessage.text),
          sendLabel: tr(context, 'a11y_send', 'Send'),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AyurezeTheme.border)),
          color: AppLook.card),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          IconButton(
            tooltip: tr(context, 'a11y_send_photo', 'Send a photo'),
            icon: const AppIcon(AppIcons.image),
            onPressed: _modalBottomSheetMenu,
            color: Clay.deep,
          ),
          Expanded(
            child: TextField(
              key: const ValueKey('chat-input'),
              onSubmitted: (value) {
                onSendMessage(textEditingController.text, TypeMessage.text);
              },
              minLines: 1,
              maxLines: 5,
              textInputAction: TextInputAction.send,
              textCapitalization: TextCapitalization.sentences,
              style: Clay.text(15, color: Clay.ink),
              controller: textEditingController,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: AyurezeTheme.surfaceMuted,
                // vertical 14 keeps the field at 48 dp tall (was 45).
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: Clay.deep)),
                hintText:
                    tr(context, AppString.type_message, 'Type your message...'),
                hintStyle: Clay.text(15, color: Clay.muted),
              ),
              focusNode: focusNode,
            ),
          ),
          IconButton(
            key: const ValueKey('chat-send'),
            tooltip: tr(context, 'a11y_send', 'Send'),
            icon: const AppIcon(AppIcons.send),
            onPressed: () =>
                onSendMessage(textEditingController.text, TypeMessage.text),
            color: Clay.deep,
          ),
        ],
      ),
    );
  }

  /// One stream per page size: a rebuild doesn't resubscribe, and Try
  /// again after an error starts a fresh one.
  Stream<QuerySnapshot>? _chatStream;
  int _chatStreamLimit = 0;
  Stream<QuerySnapshot> _stream() {
    if (_chatStream == null || _chatStreamLimit != _limit) {
      _chatStreamLimit = _limit;
      _chatStream = chatProvider.getChatStream(groupChatId, _limit);
    }
    return _chatStream!;
  }

  Widget buildListMessage() {
    return Flexible(
      child: groupChatId.isNotEmpty
          ? StreamBuilder<QuerySnapshot>(
              stream: _stream(),
              builder: (BuildContext context,
                  AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ClayEmptyState(
                        key: const ValueKey('chat-load-failed'),
                        icon: 'chat',
                        message:
                            DeskStrings.of(context)(DeskStrings.chLoadFailed),
                        actionLabel: DeskStrings.of(context)(DeskStrings.retry),
                        onAction: () => setState(() => _chatStream = null),
                      ),
                    ),
                  );
                }
                if (snapshot.hasData) {
                  listMessage = snapshot.data!.docs;
                  final pending = _pending.length;
                  if (listMessage.isNotEmpty || pending > 0) {
                    return ListView.builder(
                      padding: const EdgeInsets.all(10),
                      itemBuilder: (context, index) => index < pending
                          ? _buildPending(_pending[index])
                          : buildItem(index - pending,
                              snapshot.data?.docs[index - pending]),
                      itemCount: pending + listMessage.length,
                      reverse: true,
                      controller: listScrollController,
                    );
                  } else {
                    return Center(
                        child: Text(
                            tr(context, AppString.no_message,
                                'No message here yet...'),
                            style: Clay.text(14.5, color: Clay.muted)));
                  }
                } else {
                  return Center(
                    child: CircularProgressIndicator(color: Clay.deep),
                  );
                }
              },
            )
          : Center(
              child: CircularProgressIndicator(color: Clay.deep),
            ),
    );
  }

  Future getImageGallery() async {
    ImagePicker imagePicker = ImagePicker();
    XFile? pickedFile;

    // pickedFile = await imagePicker.getImage(source: ImageSource.gallery);
    pickedFile = await imagePicker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      galleryImageFile = File(pickedFile.path);
      if (galleryImageFile != null) {
        setState(() {
          isLoading = true;
        });
        uploadFileFromGallery();
      }
    }
  }

  Future getImageCamera() async {
    ImagePicker imagePicker = ImagePicker();
    XFile? pickedFileForCamera;

    // pickedFileForCamera = await imagePicker.getImage(source: ImageSource.camera);
    pickedFileForCamera =
        await imagePicker.pickImage(source: ImageSource.camera);
    if (pickedFileForCamera != null) {
      cameraImageFile = File(pickedFileForCamera.path);
      if (cameraImageFile != null) {
        setState(() {
          isLoading = true;
        });
        uploadFileFromCamera();
      }
    }
  }

  Future uploadFileFromGallery() async {
    String fileName = DateTime.now().millisecondsSinceEpoch.toString();
    UploadTask uploadTask =
        chatProvider.uploadFile(galleryImageFile!, fileName);
    try {
      TaskSnapshot snapshot = await uploadTask;
      imageUrlGallery = await snapshot.ref.getDownloadURL();
      setState(() {
        isLoading = false;
        onSendMessage(imageUrlGallery, TypeMessage.image);
      });
    } on FirebaseException {
      setState(() {
        isLoading = false;
      });
      if (mounted) {
        OslerToast.error(
            context, DeskStrings.of(context)(DeskStrings.chPhotoFailed));
      }
    }
  }

  Future uploadFileFromCamera() async {
    String fileName = DateTime.now().millisecondsSinceEpoch.toString();
    UploadTask uploadTask = chatProvider.uploadFile(cameraImageFile!, fileName);
    try {
      TaskSnapshot snapshot = await uploadTask;
      imageUrlCamera = await snapshot.ref.getDownloadURL();
      setState(() {
        isLoading = false;
        onSendMessage(imageUrlCamera, TypeMessage.image);
      });
    } on FirebaseException {
      setState(() {
        isLoading = false;
      });
      if (mounted) {
        OslerToast.error(
            context, DeskStrings.of(context)(DeskStrings.chPhotoFailed));
      }
    }
  }
}

/// A message written in this chat that Firestore hasn't confirmed yet.
class _PendingMessage {
  _PendingMessage(
      {required this.content, required this.type, required this.timestamp});
  final String content;
  final int type;

  /// Its Firestore id and time, kept for a retry.
  final String timestamp;
  bool failed = false;
}
