import 'package:flutter/material.dart';

import '../../design_system/theme/colors.dart';
import '../../design_system/theme/radii.dart';
import '../../images/image_decode_ceiling.dart';
import '../../images/image_size_floor.dart';
import '../../images/remote_image.dart';
import '../../images/remote_image_cache.dart';
import '../../items/cover_source.dart';
import 'generated_cover_art.dart';

/// Thumbnail of a collection row.
///
/// Resolves the first cover source that yields an image, in this order:
/// [AssetCover] → [NetworkCover] → a folder glyph (when [isNavigation] and the
/// cover is null) → [GeneratedCoverArt] from [title], which is both the
/// explicit [GeneratedCover] case and the fallback every other branch lands on.
///
/// A [FileCover] draws the generated art: a row is a catalog surface, and the
/// art an app already holds on disk is drawn by the tile. An app that wants a
/// file thumbnail in a list composes its own widget — the row's cover is one
/// parameter, not a sealed contract.
class ItemRowCover extends StatefulWidget {
  /// Creates a thumbnail for the item called [title].
  const ItemRowCover({
    required this.title,
    super.key,
    this.cover,
    this.isNavigation = false,
    this.imageCache,
    this.width = defaultWidth,
    this.height = defaultHeight,
  });

  /// The item's title. Drawn as generated art when no cover image resolves —
  /// never announced, because [build] excludes this subtree from semantics.
  final String title;

  /// The art to draw, resolved in the priority order on the class.
  final CoverSource? cover;

  /// Whether this row leads somewhere rather than being an item.
  final bool isNavigation;

  /// Where a [NetworkCover]'s bytes are read through.
  ///
  /// Carina ships no app-wide cache, so the one an app constructed is the one
  /// that arrives here. Null draws the generated art instead of fetching: a
  /// `data:` cover carries its own bytes and needs no cache, but an `http`
  /// one has nowhere to read from without it.
  final RemoteImageCache? imageCache;

  /// The slot's width. A catalog row's 60 by default.
  final double width;

  /// The slot's height. A catalog row's 80 by default.
  final double height;

  /// Width of the thumbnail a catalog row draws.
  static const double defaultWidth = 60;

  /// Height of the thumbnail a catalog row draws.
  static const double defaultHeight = 80;

  @override
  State<ItemRowCover> createState() => _ItemRowCoverState();
}

class _ItemRowCoverState extends State<ItemRowCover> {
  /// Provider for a `data:image/...` cover, decoded once per URL.
  ///
  /// Null when the cover is not a data URI, carries no data payload, is
  /// malformed, or is too small to be art — the first case falls through to
  /// the network image, the rest to the generated art.
  MemoryImage? _dataUriImage;

  @override
  void initState() {
    super.initState();
    _dataUriImage = _decodeDataUri(_urlOf(widget.cover));
  }

  @override
  void didUpdateWidget(ItemRowCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    final url = _urlOf(widget.cover);
    if (url != _urlOf(oldWidget.cover)) _dataUriImage = _decodeDataUri(url);
  }

  static String? _urlOf(CoverSource? cover) =>
      cover is NetworkCover ? cover.url : null;

  /// Parses the base64 payload once so the provider — and therefore the image
  /// cache key — is stable across rebuilds. [MemoryImage] keys on byte-list
  /// identity, so re-parsing per build would miss the cache every time.
  ///
  /// An icon-sized payload is dropped here rather than drawn: the size test
  /// rides on the bytes this already holds, so it costs no second decode.
  ///
  /// The decode ceiling is deliberately NOT applied here: it needs
  /// `MediaQuery.devicePixelRatioOf(context)`, which is only readable in
  /// [build]. Bytes come from state, the ceiling comes from the build context.
  static MemoryImage? _decodeDataUri(String? url) {
    if (url == null || !url.startsWith('data:image/')) return null;
    try {
      final data = Uri.parse(url).data;
      if (data == null) return null;
      final bytes = data.contentAsBytes();
      if (!isAboveSizeFloor(bytes)) return null;
      return MemoryImage(bytes);
    } on Object catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: _buildCover(context));

  /// The art itself. Announced by nothing — [build] excludes this subtree, and
  /// the surrounding row carries the item's name.
  Widget _buildCover(BuildContext context) {
    final colors = context.carinaColors;
    // The slot's height in physical pixels — 160 for the default 80 at dpr 2.
    //
    // Height, not width, even though the 60x80 slot is wider (0.75) than a
    // typical cover (0.67) and `BoxFit.cover` therefore binds on width for
    // those: a portrait cover ends ~12% short and is scaled up that much. The
    // other knob is worse where it matters more — audiobook art is square, and
    // capping width would leave it 33% short on every catalog row. One ceiling
    // cannot be exact for both aspect ratios, so this one takes the smaller
    // error on the taller source.
    final cacheHeight = imageDecodePixels(context, widget.height);
    final cover = widget.cover;

    if (cover is AssetCover) {
      return ClipRRect(
        borderRadius: CarinaRadii.smAll,
        child: Image.asset(
          cover.path,
          width: widget.width,
          height: widget.height,
          cacheHeight: cacheHeight,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _generatedArt(colors),
        ),
      );
    }

    if (cover is NetworkCover) {
      return ClipRRect(
        borderRadius: CarinaRadii.smAll,
        child: _buildCoverImage(cover.url, colors, cacheHeight),
      );
    }

    if (cover == null && widget.isNavigation) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: colors.secondaryBackground,
          borderRadius: CarinaRadii.smAll,
        ),
        child: Icon(Icons.folder, size: 32, color: colors.tertiaryLabel),
      );
    }

    return _generatedArt(colors);
  }

  Widget _buildCoverImage(
    String url,
    CarinaColorScheme colors,
    int cacheHeight,
  ) {
    // A base64 data URI (a feed's list rows carry these) is decoded from the
    // bytes already in hand; anything else is a cover URL, and RemoteImage —
    // never Image.network — puts its bytes on disk, so a cover drawn once is
    // drawn again after a relaunch.
    final cache = widget.imageCache;
    final ImageProvider<Object>? source;
    if (url.startsWith('data:image/')) {
      source = _dataUriImage;
    } else {
      source = cache == null ? null : RemoteImage(url, cache: cache);
    }
    if (source == null) return _generatedArt(colors);

    return Image(
      image: ResizeImage(source, height: cacheHeight),
      width: widget.width,
      height: widget.height,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => _generatedArt(colors),
    );
  }

  Widget _generatedArt(CarinaColorScheme colors) => GeneratedCoverArt(
    title: widget.title,
    width: widget.width,
    height: widget.height,
    colors: colors,
  );
}
