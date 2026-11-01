// New, written TDD-first: fablum had no processor seam, only a format switch
// inside its isolate entry point.
import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

/// A processor that reads nothing and says so.
Future<ProcessingOutcome> blankProcessor(ProcessingRequest request) async =>
    const ProcessedMetadata();

/// A processor that hands back to the root isolate.
Future<ProcessingOutcome> rootBoundProcessor(ProcessingRequest request) async =>
    const NeedsRootIsolate();

const _epub = ItemKind(id: 'epub', displayName: 'EPUB');
const _plant = ItemKind(id: 'plant', displayName: 'Plant');

void main() {
  group('ItemProcessorRegistry', () {
    test('resolves a registered kind to its processors', () {
      const registry = ItemProcessorRegistry({
        _epub: KindProcessors(
          background: blankProcessor,
          rootIsolate: rootBoundProcessor,
        ),
      });

      final processors = registry.processorsFor(_epub);

      expect(processors?.background, same(blankProcessor));
      expect(processors?.rootIsolate, same(rootBoundProcessor));
    });

    test('resolves an unregistered kind to null', () {
      const registry = ItemProcessorRegistry({
        _epub: KindProcessors(background: blankProcessor),
      });

      expect(registry.processorsFor(_plant), isNull);
    });

    test('builds a kind pair without a root-isolate continuation', () {
      const registry = ItemProcessorRegistry({
        _epub: KindProcessors(background: blankProcessor),
      });

      expect(registry.processorsFor(_epub)?.rootIsolate, isNull);
    });

    test('an empty registry resolves nothing', () {
      expect(const ItemProcessorRegistry({}).processorsFor(_epub), isNull);
    });
  });

  group('ProcessingRequest', () {
    test('carries what a worker isolate cannot look up for itself', () {
      const request = ProcessingRequest(
        storedPath: 'items/1_book.epub',
        documentsPath: '/docs',
        fileName: 'book.epub',
        extension: '.epub',
        contentHash: 'abc',
        kindId: 'epub',
      );

      expect(request.storedPath, 'items/1_book.epub');
      expect(request.documentsPath, '/docs');
      expect(request.fileName, 'book.epub');
      expect(request.extension, '.epub');
      expect(request.contentHash, 'abc');
      expect(request.kindId, 'epub');
    });
  });

  group('ProcessingOutcome', () {
    test('a kind that knows nothing about its payload returns blanks', () {
      const metadata = ProcessedMetadata();

      expect(metadata.title, isNull);
      expect(metadata.subtitle, isNull);
      expect(metadata.cover, isNull);
      expect(metadata.externalId, isNull);
      expect(metadata.extra, isNull);
    });

    test('processed metadata retains every field it was given', () {
      const metadata = ProcessedMetadata(
        title: 'Frankenstein',
        subtitle: 'Mary Shelley',
        cover: CoverSource.file('/docs/covers/1.jpg'),
        externalId: 'urn:isbn:1',
        extra: {'pageCount': 280},
      );

      expect(metadata.title, 'Frankenstein');
      expect(metadata.subtitle, 'Mary Shelley');
      expect(metadata.cover, isA<FileCover>());
      expect(metadata.externalId, 'urn:isbn:1');
      expect(metadata.extra?['pageCount'], 280);
    });

    test('a root-isolate hand-back keeps what the worker did read', () {
      const outcome = NeedsRootIsolate(
        partial: ProcessedMetadata(title: 'From the archive'),
        note: 'cover extraction failed',
      );

      expect(outcome.partial?.title, 'From the archive');
      expect(outcome.note, 'cover extraction failed');
    });

    test('a switch matches every variant with no default arm', () {
      String describe(ProcessingOutcome outcome) => switch (outcome) {
        ProcessedMetadata() => 'metadata',
        NeedsRootIsolate() => 'root',
        ProcessingFailed() => 'failed',
      };

      expect(describe(const ProcessedMetadata()), 'metadata');
      expect(describe(const NeedsRootIsolate()), 'root');
      expect(describe(const ProcessingFailed('boom')), 'failed');
    });
  });
}
