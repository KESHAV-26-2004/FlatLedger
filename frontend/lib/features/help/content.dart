const supportEmail = 'keshukumar49@gmail.com';
const developerName = 'Keshav Verma';
const ageRule =
    'FlatLedger is for adults aged 18 and over. If you believe someone under 18 has registered, please contact us so we can review the account.';
const signupAcknowledgment =
    'I am 18 or older, agree to the Terms & Conditions and have read the Privacy Policy.';

enum HelpPage {
  privacy('privacy', 'Privacy Policy', {
    'Who runs FlatLedger':
        'FlatLedger is a free shared expense app operated by $developerName in India. We do not sell your data, show ads or track you for advertising. We use no analytics trackers.',
    'Your account':
        'We use your name, email, chosen avatar and account ID to identify you, verify your email and show your profile. Google Firebase Authentication handles passwords, sign-in sessions and password resets.',
    'What your villa can see':
        'A villa is a group of people sharing expenses. We store villa names and addresses, invitations, requests, roles, expenses, splits, balances, settlement records and activity. Other members can see names, avatars and shared ledger details according to their access. People handling join requests can see applicant details. Keep private details out of descriptions and notes.',
    'Where data goes':
        'We use Google Firebase and Google Cloud to host the app, store records and operate the API. These services may process information outside India. Technical logs can include IP addresses, account or villa IDs, request paths, times and errors for security and troubleshooting. If you email us, we receive your address and what you choose to send.',
    'Cookies and device storage':
        'Firebase saves sign-in information in browser or app storage so you can stay signed in. FlatLedger remembers your appearance, last villa and tab, and caches villa lists, balances, recent activity and interrupted submissions. We use no advertising cookies. Closing the app can leave data on the device. Log out on shared devices to clear the current account’s local data. Clearing browser data may sign you out and remove pending recovery information.',
    'Retention and deletion':
        'We keep your profile while your account is active. Deletion removes your sign-in account, replaces your profile name with Deleted User and clears your profile email and avatar. Memberships become inactive. Shared ledger records, activity, invitations and audit history can remain, including internal IDs and names already written into text. Support emails and technical logs are separate from the profile.',
    'Your choices':
        'Change your name or avatar in Personal Settings. To ask for access, correction, deletion, withdrawal of consent or help with a privacy concern, email us from your registered address. We may need to verify your identity. If you withdraw permission for essential processing, we may be unable to provide the service.',
    'Age and family privacy': ageRule,
  }),
  terms('terms', 'Terms & Conditions', {
    'Using FlatLedger':
        'FlatLedger is provided free of charge by $developerName in India. You can record shared expenses, calculate splits and track settlements with other villa members.',
    'Age and permission': ageRule,
    'Recording a settlement':
        'Marking a payment records an entry in the shared ledger. FlatLedger does not move money, hold funds or verify a bank transfer. Exchange money separately and confirm receipt with the other person. Check the ledger before repeating a payment after an interruption.',
    'Your responsibilities':
        'Use accurate information, keep your login private and share invitation codes only with intended recipients. Record entries you are authorized to make. Do not impersonate others, misuse personal information, interfere with the service or attempt to access another group’s data.',
    'Mistakes and disputes':
        'Review amounts, participants and splits before saving. Resolve disagreements with the people involved. Contact us about technical problems. Cached information may be out of date during an outage.',
    'Leaving the service':
        'You can request account deletion in Personal Settings or by email. Settle outstanding balances and resolve villa ownership first. Shared records and names in past activity may remain visible after deletion.',
    'Changes and questions':
        'We publish updated terms here when the service changes. Contact us if you have questions about these terms or the privacy policy.',
  }),
  deletion('delete-account', 'Account & Data Deletion', {
    'Before you delete':
        'Settle amounts you owe and amounts owed to you in every villa. If you own a villa with other members, complete villa deletion with their approval or remove eligible members first. Contact support if you need help with a blocked request.',
    'Delete in the app':
        'Open the dashboard, then Personal Settings → your profile → Delete account. Review the checks, acknowledge that deletion is permanent and select Delete my account.',
    'Request deletion by email':
        'If you cannot sign in or prefer to request deletion outside the app, email $supportEmail from your registered address with the subject “Delete my FlatLedger account”. We may ask you to verify ownership. Never send your password, verification codes or bank details.',
    'What is removed':
        'Your sign-in account is deleted. We replace your profile name with Deleted User, clear the email and avatar, and deactivate your memberships. A villa where you are the sole owner and only member is marked inactive. You cannot restore the old account by signing up again.',
    'What remains':
        'Shared expenses, splits, payments, historical activity, audit records and internal identifiers can remain to preserve the group’s ledger. Names written into old activity or notes may still appear. Contact us about a specific record or a request to delete particular data.',
  }),
  support('support', 'Contact Support', {
    'How can we help?':
        'Need help signing in, joining a villa or understanding a balance? Tell us what you’re trying to do and where you got stuck.',
    'Questions about your account':
        'If possible, write from the email you use for FlatLedger. Keep passwords, verification codes and villa invitation codes out of your message.',
  }),
  about('about', 'About FlatLedger', {
    'Shared expenses, simplified':
        'FlatLedger helps flatmates record shared expenses, split bills and keep track of who owes whom. Recording a settlement does not transfer money.',
    'Developer': '$developerName · India',
    'Pricing': 'Free to use, with no ads or in-app purchases.',
  });

  const HelpPage(this.slug, this.title, this.sections);
  final String slug;
  final String title;
  final Map<String, String> sections;
}

enum EmailTopic {
  support(
    'Contact Support',
    'Support request',
    'What do you need help with?\n\nWhat have you already tried?',
    'Email support',
  ),
  problem(
    'Report a Problem',
    'Problem report',
    'Which screen were you on?\n\nWhat steps led to the problem?\n\nWhat did you expect?\n\nWhat happened instead? Include any error message.',
    'Write a problem report',
    guidance: {
      'What went wrong?':
          'Tell us which screen you were on, what you tapped and what happened next. If you saw an error, include the exact message and whether it happens every time.',
      'Before you send':
          'The email draft includes your platform and app version when available. If you attach a screenshot, hide names, balances and private codes first.',
    },
  ),
  feedback(
    'Send Feedback',
    'Feedback',
    'Which part of FlatLedger is this about?\n\nWhat works well or could be better?\n\nHow would your idea help your group?',
    'Share an idea',
    guidance: {
      'What would make FlatLedger better?':
          'Tell us about a feature you’d like, a step that feels confusing or something you’d like us to keep.',
      'Give us an example':
          'Think about the last time you split a bill or settled up. What would have made that easier for you and your flatmates?',
    },
  ),
  deletion(
    'Request deletion by email',
    'Delete my FlatLedger account',
    'Please delete my FlatLedger account associated with this email address.',
    'Request deletion by email',
  );

  const EmailTopic(this.label, this.subject, this.prompt, this.actionLabel, {this.guidance});
  final String label;
  final String subject;
  final String prompt;
  final String actionLabel;
  final Map<String, String>? guidance;

  Uri draft({String? version, String? platform}) {
    final body = [
      prompt,
      if (this == problem && platform != null) 'Platform — $platform',
      if (this == problem && version != null) 'Version — $version',
    ].join('\n\n');
    final subjectLine = this == deletion ? subject : 'FlatLedger — $subject';
    return Uri(
      scheme: 'mailto',
      path: supportEmail,
      query:
          'subject=${Uri.encodeComponent(subjectLine)}&body=${Uri.encodeComponent(body)}',
    );
  }
}
