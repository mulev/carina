import 'package:flutter/foundation.dart';

/// One category a source filed an entry under.
///
/// A source classifies with more than one vocabulary at a time: some terms
/// describe what an item is about, others are shelving apparatus. Which is
/// which is the dialect's answer, not carina's, so [isSubject] arrives decided
/// and this type only carries it.
@immutable
class CatalogSubject {
  /// Holds one category exactly as the source wrote it.
  ///
  /// [isSubject] defaults to true: a source publishing plain tags says nothing
  /// about vocabularies, and an unrecognised scheme is still something the
  /// item is about. A dialect that recognises its own apparatus passes false.
  const CatalogSubject({
    required this.term,
    this.label,
    this.scheme,
    this.isSubject = true,
  });

  /// The source's own term.
  final String term;

  /// The source's own label for [term], or null where it wrote none.
  final String? label;

  /// The vocabulary this term was filed under, as the source named it. Opaque
  /// to carina; [vocabulary] only normalises it for the app to compare.
  final String? scheme;

  /// Whether this category names something the item is about, rather than
  /// shelving apparatus.
  final bool isSubject;

  /// What a reader sees: the source's own label where it gave one, else the
  /// term. Never translated, never title-cased.
  String get displayLabel =>
      (label != null && label!.isNotEmpty) ? label! : term;

  /// [scheme]'s last path segment, lower-cased, so a bare spelling and a full
  /// URI answer the same. Null where the category names no scheme at all.
  String? get vocabulary {
    final value = scheme;
    if (value == null || value.isEmpty) return null;
    final parts = value.split('/').where((p) => p.isNotEmpty);
    return (parts.isEmpty ? value : parts.last).toLowerCase();
  }

  @override
  bool operator ==(Object other) =>
      other is CatalogSubject &&
      other.term == term &&
      other.label == label &&
      other.scheme == scheme &&
      other.isSubject == isSubject;

  @override
  int get hashCode => Object.hash(term, label, scheme, isSubject);

  @override
  String toString() =>
      'CatalogSubject($term, label: $label, scheme: $scheme, '
      'isSubject: $isSubject)';
}
