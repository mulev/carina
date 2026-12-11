import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('redactSecrets', () {
    test('redacts key in a request URL', () {
      expect(
        redactSecrets(
          'HTTP GET attempt 1/2 (timeout: 10s) -> '
          'https://www.googleapis.com/books/v1/volumes'
          '?q=isbn:123&key=AIzaSyExampleSecret&maxResults=1',
        ),
        'HTTP GET attempt 1/2 (timeout: 10s) -> '
        'https://www.googleapis.com/books/v1/volumes'
        '?q=isbn:123&key=REDACTED&maxResults=1',
      );
    });

    test('redacts api_key', () {
      expect(
        redactSecrets('GET https://x.test/v1?api_key=secret&page=2'),
        'GET https://x.test/v1?api_key=REDACTED&page=2',
      );
    });

    test('redacts apiKey', () {
      expect(
        redactSecrets('GET https://x.test/v1?apiKey=secret&page=2'),
        'GET https://x.test/v1?apiKey=REDACTED&page=2',
      );
    });

    test('redacts access_token', () {
      expect(
        redactSecrets('GET https://x.test/v1?access_token=secret'),
        'GET https://x.test/v1?access_token=REDACTED',
      );
    });

    test('redacts token', () {
      expect(
        redactSecrets('Fetching https://x.test/feed.xml?token=secret'),
        'Fetching https://x.test/feed.xml?token=REDACTED',
      );
    });

    test('redacts signature', () {
      expect(
        redactSecrets('GET https://x.test/v1?signature=abc%3Ddef&q=a'),
        'GET https://x.test/v1?signature=REDACTED&q=a',
      );
    });

    test('matches parameter names case-insensitively', () {
      expect(
        redactSecrets('https://x.test/v1?KEY=secret&Access_Token=other'),
        'https://x.test/v1?KEY=REDACTED&Access_Token=REDACTED',
      );
    });

    test('redacts prefixed names such as app_key and refresh_token', () {
      expect(
        redactSecrets(
          'https://x.test/v1?app_key=one&refresh_token=two&id_token=three',
        ),
        'https://x.test/v1?app_key=REDACTED&refresh_token=REDACTED'
        '&id_token=REDACTED',
      );
    });

    test('redacts every occurrence', () {
      expect(
        redactSecrets('https://x.test/v1?token=one&q=a&token=two'),
        'https://x.test/v1?token=REDACTED&q=a&token=REDACTED',
      );
    });

    test('stops at the next parameter', () {
      expect(
        redactSecrets('https://x.test/v1?key=secret&q=keep-me'),
        'https://x.test/v1?key=REDACTED&q=keep-me',
      );
    });

    test('stops at whitespace so trailing prose survives', () {
      expect(
        redactSecrets('failed: https://x.test/v1?key=secret after 2 attempts'),
        'failed: https://x.test/v1?key=REDACTED after 2 attempts',
      );
    });

    test('stops at the fragment', () {
      expect(
        redactSecrets('https://x.test/v1?key=secret#top'),
        'https://x.test/v1?key=REDACTED#top',
      );
    });

    test('redacts an empty value', () {
      expect(
        redactSecrets('https://x.test/v1?key=&q=a'),
        'https://x.test/v1?key=REDACTED&q=a',
      );
    });

    test('leaves names that merely contain a sensitive name', () {
      const message =
          'https://x.test/v1?keyword=abc&tokenizer=on&monkey=yes&subtoken=no';
      expect(redactSecrets(message), message);
    });

    test('leaves a message with no assignment untouched', () {
      const message = 'Parsed successfully - title: The Master and Margarita';
      expect(redactSecrets(message), message);
    });

    test('redacts the URI a ClientException prints', () {
      expect(
        redactSecrets(
          'ClientException: Connection reset, '
          'uri=https://www.googleapis.com/books/v1/volumes?key=AIzaSySecret',
        ),
        'ClientException: Connection reset, '
        'uri=https://www.googleapis.com/books/v1/volumes?key=REDACTED',
      );
    });
  });
}
