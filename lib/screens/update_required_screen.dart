import 'package:flutter/material.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:url_launcher/url_launcher.dart';

import '../localization/localization_constant.dart';
import '../services/app_update.dart';
import '../theme/ayureze_theme.dart';

/// Shown over the whole app while [AppUpdate.required] is true: this build
/// is older than the gate's `min_build`. The only ways on are installing
/// the update or checking again (the gate may have lowered the minimum).
class UpdateRequiredScreen extends StatefulWidget {
  const UpdateRequiredScreen({Key? key}) : super(key: key);

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen> {
  bool _checking = false;
  bool _openFailed = false;

  /// The app language's text, English if the key or localisation is missing.
  String _t(String key, String english) => _tr(key) ?? english;

  String? _tr(String key) {
    try {
      final v = getTranslated(context, key);
      return (v == null || v.isEmpty) ? null : v;
    } catch (_) {
      return null;
    }
  }

  Future<void> _open() async {
    bool ok = false;
    try {
      ok = await launchUrl(Uri.parse(AppUpdate.updateUrl),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (mounted) setState(() => _openFailed = !ok);
  }

  Future<void> _retry() async {
    setState(() => _checking = true);
    await AppUpdate.check();
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        key: const Key('update_required'),
        backgroundColor: AyurezeTheme.canvas,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppIcon(AppIcons.systemUpdate,
                        size: 56, color: AyurezeTheme.healingGreen100),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        _t('update_required_title', 'Update required'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: AyurezeTheme.fontSerif,
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                            color: AyurezeTheme.lightTextPrimary),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _t('update_required_body',
                          'This version of the AyurEze doctor app is no longer supported. Please install the latest version to keep using the app.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16,
                          height: 1.4,
                          color: AyurezeTheme.lightTextSecondary),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton.icon(
                      key: const Key('update_required_download'),
                      onPressed: _open,
                      icon: const AppIcon(AppIcons.download),
                      label: Text(_t('update_required_button', 'Download update')),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: AyurezeTheme.clayGreen,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('update_required_retry'),
                      onPressed: _checking ? null : _retry,
                      style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      child: _checking
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_t('update_required_retry', 'Check again')),
                    ),
                    if (_openFailed) ...[
                      const SizedBox(height: 12),
                      Text(
                        _t('update_required_open_failed',
                            "Couldn't open the link. Please open it in your browser:"),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AyurezeTheme.remoteRed100),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(AppUpdate.updateUrl,
                          textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
