/// Carina's acquisition pipeline: the processor seam an app registers, the
/// runner that copies and hashes an incoming file off the main thread, the
/// duplicate scan, and the pipeline that turns the three into a stored item.
///
/// The outcome type is `ItemImportResult` from `items.dart`, where it is
/// declared with the item contract it is generic over.
library;

export 'src/acquisition/duplicate_item_sheet.dart';
export 'src/acquisition/duplicate_scan.dart';
export 'src/acquisition/isolate_worker_pool.dart';
export 'src/acquisition/item_download_manager.dart';
export 'src/acquisition/item_download_service.dart';
export 'src/acquisition/item_fingerprint.dart';
export 'src/acquisition/item_import_pipeline.dart';
export 'src/acquisition/item_processing_runner.dart';
export 'src/acquisition/item_processor.dart';
export 'src/acquisition/storage_permission.dart';
