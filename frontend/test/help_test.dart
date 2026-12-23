import 'dart:io';

import 'package:flatledger/features/auth/signup/signup_screen.dart';
import 'package:flatledger/features/help/help_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/public_pages.dart';

void main() {
  testWidgets('each support action has its own guidance and email button', (tester) async {
    const headings = {
      EmailTopic.support: 'How can we help?',
      EmailTopic.problem: 'What went wrong?',
      EmailTopic.feedback: 'What would make FlatLedger better?',
    };
    for (final topic in headings.keys) {
      await tester.pumpWidget(MaterialApp(
        home: HelpScreen(page: HelpPage.support, topic: topic),
      ));
      await tester.pumpAndSettle();
      expect(find.text(headings[topic]!), findsOneWidget);
      expect(find.text(topic.actionLabel), findsOneWidget);
      expect(find.text(HelpPage.deletion.title),
          topic == EmailTopic.support ? findsOneWidget : findsNothing);
    }
  });

  test('public pages match the in-app policies and the approved contact', () {
    for (final page in HelpPage.values) {
      final html = File('web/${page.slug}.html').readAsStringSync().replaceAll('\r\n', '\n');
      expect(html, renderPage(page), reason: 'Run dart tool/public_pages.dart');
      expect(html, contains('mailto:$supportEmail'));
    }
    expect(ageRule, contains('18'));
    expect(signupAcknowledgment, contains('18'));
  });

  test('email drafts are addressed correctly and include only intended metadata', () {
    for (final topic in EmailTopic.values) {
      final draft = topic.draft(version: '1.0 (build 1)', platform: 'iOS web');
      expect(draft.scheme, 'mailto');
      expect(draft.path, supportEmail);
      expect(draft.queryParameters['subject'], contains(topic.subject));
      expect(draft.queryParameters['body']!.contains('iOS web'), topic == EmailTopic.problem);
    }
  });

  testWidgets('sign-up requires an explicit acknowledgment and keeps the form on policy return', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: SignupScreen())));
    final checkbox = find.byType(CheckboxListTile);
    expect(tester.widget<CheckboxListTile>(checkbox).value, isFalse);
    final form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isFalse);
    await tester.pump();
    expect(find.textContaining('Confirm your age'), findsOneWidget);
    await tester.ensureVisible(checkbox);
    await tester.pumpAndSettle();
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(checkbox).value, isTrue);
  });

  testWidgets('support and deletion instructions are available without sign-in', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HelpLinks())));
    await tester.tap(find.text('Contact Support'));
    await tester.pumpAndSettle();
    expect(find.text('Copy email address'), findsOneWidget);
    final deletion = find.text(HelpPage.deletion.title);
    await tester.ensureVisible(deletion);
    await tester.tap(deletion);
    await tester.pumpAndSettle();
    expect(find.text('Before you delete'), findsOneWidget);
  });
}
