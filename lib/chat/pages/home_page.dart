import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'package:doctro/chat/chat_contacts.dart';
import 'package:doctro/chat/utils/utilities.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/motion.dart' show SkeletonLines;
import 'package:doctro/theme/lively_inputs.dart';

import '../widgets/widgets.dart';
import 'pages.dart';

class HomePage extends StatefulWidget {
  /// The doctor's own patients (tests pass their own; the app asks the
  /// server for the signed-in doctor's visits).
  final ChatContactsLoader? loadContacts;

  /// The patient's chat id when the list didn't carry it (tests pass their
  /// own; the app asks the server for the visit's details).
  final ChatIdResolver? resolveChatId;

  HomePage({Key? key, this.loadContacts, this.resolveChatId}) : super(key: key);

  @override
  State createState() => HomePageState();
}

/// Chats: only the patients this doctor has visits with (from the server),
/// searchable within that list. Nobody else is ever listed.
class HomePageState extends State<HomePage> {
  final ScrollController listScrollController = ScrollController();
  final TextEditingController _search = TextEditingController();

  bool isLoading = false;

  Future<List<ChatContact>>? _contacts;

  Future<List<ChatContact>> _load() =>
      _contacts ??= (widget.loadContacts ?? loadChatContacts)(context);

  @override
  void dispose() {
    _search.dispose();
    listScrollController.dispose();
    super.dispose();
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

  Future<void> _open(ChatContact contact) async {
    if (Utilities.isKeyboardShowing()) {
      Utilities.closeKeyboard(context);
    }
    String? peerId = contact.firebaseUid;
    if (peerId == null) {
      setState(() => isLoading = true);
      try {
        peerId =
            await (widget.resolveChatId ?? resolveChatId)(context, contact);
      } catch (_) {
        peerId = null;
      }
      if (!mounted) return;
      setState(() => isLoading = false);
    }
    if (peerId == null || peerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(DeskStrings.of(context)(DeskStrings.chNotReady))));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          peerId: peerId!,
          peerAvatar: contact.imageUrl,
          peerNickname: contact.name,
          token: '',
          isNavigate: 'chatHome',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = DeskStrings.of(context);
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
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: onBackPress,
        child: Stack(
          children: <Widget>[
            FutureBuilder<List<ChatContact>>(
              future: _load(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ClayEmptyState(
                        key: const ValueKey('chat-list-failed'),
                        icon: 'chat',
                        message: t(DeskStrings.chListFailed),
                        actionLabel: t(DeskStrings.retry),
                        onAction: () => setState(() => _contacts = null),
                      ),
                    ),
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  // Lively: rows shaped like the chats, shimmering (still
                  // under reduce motion); flag off: the spinner as before.
                  if (LivelyUi.on) return const ChatListSkeleton();
                  return Center(
                    child: CircularProgressIndicator(color: Clay.deep),
                  );
                }
                final all = snapshot.data ?? const <ChatContact>[];
                if (all.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ClayEmptyState(
                          key: const ValueKey('chat-list-empty'),
                          icon: 'chat',
                          message: t(DeskStrings.chEmpty),
                          // Lively: the next step (patients book open hours).
                          actionLabel: LivelyUi.on
                              ? tr(context, AppString.drawer_schedule_timing,
                                  'Schedule Timings')
                              : null,
                          actionIcon: AppIcons.clock,
                          onAction: () =>
                              Navigator.pushNamed(context, 'Schedule Timings')),
                    ),
                  );
                }
                final shown = filterChatContacts(all, _search.text);
                return Column(children: [
                  if (LivelyUi.on)
                    // Lively: the shared Lively search pill (flag off: the
                    // glass card below, as before).
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                      child: LivelySearchField(
                        fieldKey: const ValueKey('chat-search'),
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        hint: t(DeskStrings.chSearch),
                        moreHints: [
                          tr(context, 'lively_try_patient_name',
                              'Try a patient’s name'),
                        ],
                        clearLabel:
                            tr(context, 'lively_clear_search', 'Clear search'),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                      child: GlassCard(
                        radius: 22,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 2),
                        child: Row(children: [
                          AppIcon(AppIcons.search, size: 18, color: Clay.muted),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              key: const ValueKey('chat-search'),
                              controller: _search,
                              onChanged: (_) => setState(() {}),
                              style: Clay.text(15),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                hintText: t(DeskStrings.chSearch),
                                hintStyle: Clay.text(14, color: Clay.muted),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  Expanded(
                    child: shown.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: ClayEmptyState(
                                  key: const ValueKey('chat-search-empty'),
                                  icon: 'chat',
                                  message: t(DeskStrings.chNoMatch)),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(0, 0, 0, 10),
                            itemBuilder: (context, index) =>
                                buildItem(context, shown[index]),
                            itemCount: shown.length,
                            controller: listScrollController,
                          ),
                  ),
                ]);
              },
            ),
            Positioned(
              child: isLoading ? LoadingView() : const SizedBox.shrink(),
            )
          ],
        ),
      ),
    );
  }

  Widget buildItem(BuildContext context, ChatContact contact) {
    return GlassCard(
      key: ValueKey('chat-contact-${contact.userId}'),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      radius: 22,
      padding: const EdgeInsets.all(14),
      onTap: () => _open(contact),
      child: Row(
        children: <Widget>[
          PersonAvatar(
              name: contact.name, imageUrl: contact.imageUrl, size: 50),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  contact.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Clay.text(15.5, weight: FontWeight.w700),
                ),
                if (contact.visitDate.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    contact.visitDate,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Clay.text(13.5, color: Clay.muted),
                  ),
                ],
              ],
            ),
          ),
          AppIcon(AppIcons.chevronRight, color: Clay.muted),
        ],
      ),
    );
  }
}

/// The chats list while it loads (Lively look): a few rows shaped like the
/// patient rows (a round photo and two lines), with the app's skeleton
/// shimmer. Read once to the screen reader as loading.
class ChatListSkeleton extends StatelessWidget {
  final int rows;
  const ChatListSkeleton({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xFF2E3833) : const Color(0xFFE3E8E1);
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: ListView(
        key: const ValueKey('chat-list-skeleton'),
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
        children: [
          // Where the search pill will be.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                  color: base.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
          for (var i = 0; i < rows; i++)
            GlassCard(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration:
                      BoxDecoration(color: base, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Expanded(child: SkeletonLines(lines: 2, base: base)),
              ]),
            ),
        ],
      ),
    );
  }
}
