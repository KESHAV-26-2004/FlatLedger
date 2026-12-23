// Run dart tool/public_pages.dart from frontend after editing help content.
import 'dart:convert';
import 'dart:io';

import 'package:flatledger/features/help/content.dart';

String renderPage(HelpPage page) {
  const escape = HtmlEscape();
  final title = escape.convert(page.title);
  final description = escape.convert(page.sections.values.first);
  final canonical = 'https://flatledger-keshav.web.app/${page.slug}';
  final sections = page.sections.entries
      .map(
        (entry) =>
            '<h2>${escape.convert(entry.key)}</h2>\n<p>${escape.convert(entry.value)}</p>',
      )
      .join('\n');
  final links = HelpPage.values
      .where((other) => other != page)
      .map(
        (other) =>
            '<a href="/${other.slug}">${escape.convert(other.title)}</a>',
      )
      .join('\n');
  final topic =
      page == HelpPage.deletion ? EmailTopic.deletion : EmailTopic.support;
  return '''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>$title · FlatLedger</title>
<meta name="description" content="$description">
<link rel="canonical" href="$canonical">
<link rel="icon" href="/icons/Icon-192.png">
<link rel="stylesheet" href="/help.css">
</head>
<body>
<header><a href="/"><img alt="" src="/icons/Icon-192.png" width="36" height="36">FlatLedger</a></header>
<main>
<h1>$title</h1>
$sections
<address><a href="${escape.convert(topic.draft().toString())}">$supportEmail</a></address>
</main>
<footer><nav aria-label="More from FlatLedger">
$links
</nav></footer>
</body>
</html>
''';
}

void main() {
  for (final page in HelpPage.values) {
    File('web/${page.slug}.html').writeAsStringSync(renderPage(page));
  }
}
