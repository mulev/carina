// Ported from fablum's `fablum_widgets_binding_test.dart`: the predicate cases
// only, which need no binding of their own.
import 'package:carina/carina.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaWidgetsBinding.isPhantomZeroPointer', () {
    test('drops PointerDownEvent at Offset.zero', () {
      const event = PointerDownEvent();
      expect(event.position, Offset.zero);
      expect(CarinaWidgetsBinding.isPhantomZeroPointer(event), isTrue);
    });

    test('drops PointerUpEvent at Offset.zero', () {
      const event = PointerUpEvent();
      expect(event.position, Offset.zero);
      expect(CarinaWidgetsBinding.isPhantomZeroPointer(event), isTrue);
    });

    test('forwards PointerDownEvent at non-zero position', () {
      const event = PointerDownEvent(position: Offset(10, 10));
      expect(CarinaWidgetsBinding.isPhantomZeroPointer(event), isFalse);
    });

    test('forwards PointerHoverEvent at Offset.zero', () {
      const event = PointerHoverEvent();
      expect(event.position, Offset.zero);
      expect(CarinaWidgetsBinding.isPhantomZeroPointer(event), isFalse);
    });

    test('forwards PointerMoveEvent at Offset.zero', () {
      const event = PointerMoveEvent();
      expect(event.position, Offset.zero);
      expect(CarinaWidgetsBinding.isPhantomZeroPointer(event), isFalse);
    });
  });
}
