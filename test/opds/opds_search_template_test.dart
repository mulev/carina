import 'dart:io';

import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

/// The catalog's own address as it is saved — the key everything in this phase
/// is reconciled against.
final Uri catalogUri = Uri.parse('https://www.gutenberg.org/ebooks.opds/');

void main() {
  /// Project Gutenberg's recorded OpenSearch description. Three `<Url>`
  /// elements and three examples, read from the archive rather than retyped.
  final recorded = File(
    'test/fixtures/opds/bodies/c1a4cdc73409f4d6',
  ).readAsStringSync();

  group('fromDescription', () {
    test('takes the atom endpoint, not the web page or the suggestions', () {
      final service = OpdsSearchTemplate.fromDescription(recorded, catalogUri);

      expect(
        service!.template,
        'https://www.gutenberg.org/ebooks/search.opds/?query={searchTerms}',
      );
    });

    test('the examples are the catalog\'s own words, in document order', () {
      final service = OpdsSearchTemplate.fromDescription(recorded, catalogUri);

      expect(service!.examples, [
        'shakespeare hamlet',
        'doyle detective',
        'love stories',
      ]);
    });

    test('a description with no atom endpoint describes no catalog', () {
      const xml = '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="text/html" template="https://www.gutenberg.org/s?q={searchTerms}"/>
</OpenSearchDescription>''';

      expect(OpdsSearchTemplate.fromDescription(xml, catalogUri), isNull);
    });

    test('an atom endpoint with no placeholder is not a template', () {
      const xml = '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml" template="https://www.gutenberg.org/s"/>
</OpenSearchDescription>''';

      expect(OpdsSearchTemplate.fromDescription(xml, catalogUri), isNull);
    });

    test('malformed XML is not a description', () {
      expect(
        OpdsSearchTemplate.fromDescription(
          '<OpenSearchDescription>',
          catalogUri,
        ),
        isNull,
      );
    });

    test('a document that is not a description is not one', () {
      expect(
        OpdsSearchTemplate.fromDescription(
          '<feed xmlns="http://www.w3.org/2005/Atom"/>',
          catalogUri,
        ),
        isNull,
      );
    });

    test('no examples is an empty list, never null', () {
      const xml = '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml" template="/s?q={searchTerms}"/>
</OpenSearchDescription>''';

      expect(
        OpdsSearchTemplate.fromDescription(xml, catalogUri)!.examples,
        <String>[],
      );
    });
  });

  group('reconcile', () {
    test('adopts the path and query under the catalog\'s own origin', () {
      // The recording names http://m.gutenberg.org, a host that appears in none
      // of Gutenberg's own feeds.
      expect(
        OpdsSearchTemplate.reconcile(
          'http://m.gutenberg.org/ebooks/search.opds/?query={searchTerms}',
          catalogUri,
        ),
        'https://www.gutenberg.org/ebooks/search.opds/?query={searchTerms}',
      );
    });

    test('a stranger\'s host is refused outright', () {
      expect(
        OpdsSearchTemplate.reconcile(
          'https://evilgutenberg.org/ebooks/search.opds/?query={searchTerms}',
          catalogUri,
        ),
        isNull,
      );
    });

    test('a relative template is the catalog\'s own', () {
      expect(
        OpdsSearchTemplate.reconcile('/find?q={searchTerms}', catalogUri),
        'https://www.gutenberg.org/find?q={searchTerms}',
      );
    });

    test('a template with no query keeps none of the catalog\'s', () {
      expect(
        OpdsSearchTemplate.reconcile(
          '/find/{searchTerms}',
          Uri.parse('https://www.gutenberg.org/ebooks.opds/?sort=downloads'),
        ),
        'https://www.gutenberg.org/find/{searchTerms}',
      );
    });

    test('a port the catalog named is kept', () {
      expect(
        OpdsSearchTemplate.reconcile(
          '/search?q={searchTerms}',
          Uri.parse('http://localhost:8080/opds/'),
        ),
        'http://localhost:8080/search?q={searchTerms}',
      );
    });
  });
}
