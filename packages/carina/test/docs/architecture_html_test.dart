import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../../tool/build_architecture_html.dart';

/// `docs/02-architecture/overview.html` is generated, so it can only be
/// trusted if something fails when the markdown moves and
/// `dart run tool/build_architecture_html.dart` does not.
///
/// The tool's paths are relative to the repo root, where `docs/` and `tool/`
/// live; this suite runs from `packages/carina`, two levels below it.
void main() {
  test('the checked-in HTML matches the markdown on disk', () {
    final markdown = File('../../$markdownPath');
    final html = File('../../$htmlPath');

    expect(markdown.existsSync(), isTrue, reason: 'missing $markdownPath');
    expect(html.existsSync(), isTrue, reason: 'missing $htmlPath');
    expect(
      html.readAsStringSync(),
      architectureHtml(markdown.readAsStringSync()),
      reason:
          'the architecture page moved without its HTML — run '
          '`dart run tool/build_architecture_html.dart` from the repo root',
    );
  });

  test('every mermaid block in the markdown reaches the page', () {
    final markdown = File('../../$markdownPath').readAsStringSync();
    final fence = RegExp(r'^```mermaid$', multiLine: true);
    final blocks = fence.allMatches(markdown).length;

    expect(
      blocks,
      greaterThan(0),
      reason: 'the page is diagrams; a version with none is a regression',
    );
    // The markdown rides in the page verbatim and the viewer turns each
    // fenced block into one `.mermaid` host at load, so the fences carried
    // into the HTML are what a browser will try to render.
    expect(fence.allMatches(architectureHtml(markdown)).length, blocks);
  });
}
