import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// The privacy policy and terms the AyurEze admin panel publishes as HTML
/// in `GET setting` (`privacy_policy`, `terms_and_conditions`), the same
/// fields the patient app shows. The app has no policy text of its own: a
/// page the server didn't send is not offered.
class LegalTexts {
  final String? privacyPolicy;
  final String? termsAndConditions;

  const LegalTexts({this.privacyPolicy, this.termsAndConditions});

  static bool _has(String? html) => (html ?? '').trim().isNotEmpty;
  bool get hasPrivacyPolicy => _has(privacyPolicy);
  bool get hasTerms => _has(termsAndConditions);
}

/// Renders one server-written legal page in the app. [loader] fetches the
/// HTML (null or empty: couldn't get it). [htmlView] draws it; null uses
/// [LegalHtmlView]. Tests pass fakes for both.
class LegalPage extends StatefulWidget {
  final String title;
  final Future<String?> Function() loader;
  final Widget Function(String html)? htmlView;

  /// The text Settings already has: shown at once, while [loader] fetches
  /// the current one.
  final String? initial;

  const LegalPage({
    super.key,
    required this.title,
    required this.loader,
    this.htmlView,
    this.initial,
  });

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late String? _html =
      (widget.initial ?? '').trim().isEmpty ? null : widget.initial;
  late bool _loading = _html == null;

  @override
  void initState() {
    super.initState();
    _load(quiet: _html != null);
  }

  /// [quiet]: the text already showing stays while the current one comes,
  /// and stays if it can't be fetched.
  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _html = null;
      });
    }
    String? html;
    try {
      html = await widget.loader();
    } catch (_) {
      html = null;
    }
    if (!mounted) return;
    final fresh = (html ?? '').trim().isEmpty ? null : html;
    if (quiet && (fresh == null || fresh == _html)) return;
    setState(() {
      _loading = false;
      _html = fresh;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LivelyUi.on ? Lively.cream : null,
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon:
              AppIcon(AppIcons.back, color: AyurezeTheme.forestDeep, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        // Lively: the page's name is on the reading layout's block (or
        // over the spinner), not repeated in the bar.
        title: LivelyUi.on && (_loading || _html != null)
            ? null
            : Text(
                widget.title,
                style: TextStyle(color: AyurezeTheme.textPrimary),
              ),
        backgroundColor: LivelyUi.on ? Colors.transparent : null,
      ),
      extendBodyBehindAppBar: LivelyUi.on,
      body: LivelyUi.on
          ? LivelyBackdrop(
              header: 220,
              child: SafeArea(
                  child: Padding(
                      padding: const EdgeInsets.only(top: kToolbarHeight),
                      child: _body(context))))
          : SafeArea(top: false, child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) {
      // The page's name at once, the spinner under it.
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Text(
            widget.title,
            key: const ValueKey('legal-loading-title'),
            style: TextStyle(
              fontSize: 22,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: AyurezeTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: CircularProgressIndicator(
              key: const ValueKey('legal-loading'),
              semanticsLabel: widget.title,
              color: AyurezeTheme.forestDeep,
            ),
          ),
        ],
      );
    }
    final html = _html;
    if (html == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ScreenStrings.of(context)(ScreenStrings.stLegalFailed),
                key: const ValueKey('legal-error'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AyurezeTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 120),
                child: OutlinedButton(
                  key: const ValueKey('legal-retry'),
                  onPressed: () => _load(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AyurezeTheme.textPrimary,
                    minimumSize: const Size(120, 48),
                  ),
                  child: Text(DeskStrings.of(context)(DeskStrings.retry)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final page = (widget.htmlView ?? (h) => LegalHtmlView(html: h))(html);
    if (!LivelyUi.on) return page;
    // Lively: a reading layout: the page's name on a colour block, the
    // text on a white sheet with room around it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LivelyBlockCard(
          key: const ValueKey('legal-reading-title'),
          block: LivelyBlock.paleBlue,
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Semantics(
            header: true,
            child: Text(widget.title,
                style: Lively.heading(24, color: LivelyBlock.paleBlue.ink)),
          ),
        ),
        Expanded(
          child: Container(
            key: const ValueKey('legal-reading-sheet'),
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            decoration: BoxDecoration(
              color: AyurezeTheme.surface,
              borderRadius: BorderRadius.circular(Lively.radiusCard),
              boxShadow: Lively.lift,
            ),
            clipBehavior: Clip.antiAlias,
            child: page,
          ),
        ),
      ],
    );
  }
}

/// `#rrggbb` for CSS.
String _hex(Color c) {
  int ch(double v) => (v * 255).round().clamp(0, 255);
  String two(int v) => v.toRadixString(16).padLeft(2, '0');
  return '#${two(ch(c.r))}${two(ch(c.g))}${two(ch(c.b))}';
}

/// The full document [LegalHtmlView] loads: the server's [body] inside a
/// page that allows no scripts, frames or remote fetches (pictures only),
/// in the app's colours and a readable size.
String legalHtmlDocument(
  String body, {
  required Color text,
  required Color background,
}) {
  final fg = _hex(text);
  final bg = _hex(background);
  return '<!DOCTYPE html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; '
      'img-src https: data:; style-src \'unsafe-inline\'">'
      '<style>'
      'html,body{margin:0;background:$bg;color:$fg;}'
      'body{padding:16px 16px 40px;font-family:sans-serif;font-size:17px;'
      'line-height:1.6;word-wrap:break-word;}'
      'h1,h2,h3,h4{line-height:1.3;}'
      'a{color:$fg;text-decoration:underline;}'
      'img{max-width:100%;height:auto;}'
      'table{max-width:100%;}'
      '</style></head><body>$body</body></html>';
}

/// Shows server HTML in a web view with JavaScript off. A tapped link
/// opens in the phone's browser (or mail/phone app), never inside the page.
class LegalHtmlView extends StatefulWidget {
  final String html;
  const LegalHtmlView({super.key, required this.html});

  @override
  State<LegalHtmlView> createState() => _LegalHtmlViewState();
}

class _LegalHtmlViewState extends State<LegalHtmlView> {
  late final WebViewController _controller;

  static const _external = {'http', 'https', 'mailto', 'tel'};

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setBackgroundColor(AyurezeTheme.surface)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          final uri = Uri.tryParse(request.url);
          if (uri == null) return NavigationDecision.prevent;
          // The page itself (loadHtmlString loads it as about:blank or data:).
          if (uri.scheme == 'about' || uri.scheme == 'data') {
            return NavigationDecision.navigate;
          }
          if (_external.contains(uri.scheme)) {
            launchUrl(uri, mode: LaunchMode.externalApplication)
                .catchError((_) => false);
          }
          return NavigationDecision.prevent;
        },
      ))
      ..loadHtmlString(legalHtmlDocument(
        widget.html,
        text: AyurezeTheme.textPrimary,
        background: AyurezeTheme.surface,
      ));
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}
