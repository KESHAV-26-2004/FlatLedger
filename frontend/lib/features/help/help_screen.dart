import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'content.dart';

export 'content.dart';

Future<void> openHelp(
  BuildContext context,
  HelpPage page, {
  EmailTopic topic = EmailTopic.support,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => HelpScreen(page: page, topic: topic)),
  );
}

class HelpLinks extends StatelessWidget {
  const HelpLinks({super.key, this.supportOnly = false});

  final bool supportOnly;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (final page in [
          if (!supportOnly) ...[HelpPage.terms, HelpPage.privacy],
          HelpPage.support,
        ])
          TextButton(
            onPressed: () => openHelp(context, page),
            child: Text(page == HelpPage.terms ? 'Terms' : page.title),
          ),
      ],
    );
  }
}

class AppVersion extends StatelessWidget {
  const AppVersion({super.key});

  static final version = _load();

  static Future<String> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isEmpty) return 'Unavailable';
      return info.buildNumber.isEmpty
          ? info.version
          : '${info.version} (build ${info.buildNumber})';
    } catch (_) {
      return 'Unavailable';
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: version,
    builder: (_, snapshot) => Text(snapshot.data ?? '…'),
  );
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({
    super.key,
    required this.page,
    this.topic = EmailTopic.support,
  });

  final HelpPage page;
  final EmailTopic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final support = page == HelpPage.support;
    final action = page == HelpPage.deletion ? EmailTopic.deletion : topic;
    final sections = support ? topic.guidance ?? page.sections : page.sections;
    return Scaffold(
      appBar: AppBar(title: Text(support ? topic.label : page.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            for (final section in sections.entries) ...[
              Text(
                section.key,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                section.value,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 22),
            ],
            if (page == HelpPage.about)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('App version'),
                subtitle: AppVersion(),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SelectableText(
                      supportEmail,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder<String>(
                      future: AppVersion.version,
                      builder:
                          (_, version) => FilledButton.icon(
                            icon: const Icon(Icons.mail_outline_rounded),
                            onPressed:
                                () => _compose(context, action, version.data),
                            label: Text(
                              support || page == HelpPage.deletion
                                  ? action.actionLabel
                                  : 'Open email app',
                            ),
                          ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy email address'),
                      onPressed: () => _copy(context),
                    ),
                  ],
                ),
              ),
            ),
            if (support && topic == EmailTopic.support)
              TextButton(
                onPressed: () => openHelp(context, HelpPage.deletion),
                child: Text(HelpPage.deletion.title),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _compose(
    BuildContext context,
    EmailTopic action,
    String? version,
  ) async {
    final platform = defaultTargetPlatform.name;
    final uri = action.draft(
      version: version,
      platform: kIsWeb ? '$platform web' : platform,
    );
    try {
      if (await launchUrl(uri, webOnlyWindowName: '_self')) return;
    } catch (_) {
      // The address remains selectable when a device has no email handler.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Couldn’t open email. Copy the address to your email app.',
          ),
        ),
      );
    }
  }

  Future<void> _copy(BuildContext context) async {
    String message;
    try {
      await Clipboard.setData(const ClipboardData(text: supportEmail));
      message = 'Email address copied';
    } catch (_) {
      message = 'Select the email address above to copy it.';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
