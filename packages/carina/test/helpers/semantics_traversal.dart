import 'package:flutter/semantics.dart';

/// Every non-empty label in [node]'s subtree — the node itself first, then its
/// children in semantic traversal order, which is the order VoiceOver and
/// TalkBack swipe through.
///
/// `visitChildren` is deliberately not used: it walks hit-test order, so it
/// would pass a wrong focus order.
List<String> semanticsLabelsInTraversalOrder(SemanticsNode node) {
  final labels = <String>[];
  void visit(SemanticsNode current) {
    if (current.label.isNotEmpty) labels.add(current.label);
    for (final child in current.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      visit(child);
    }
  }

  visit(node);
  return labels;
}
