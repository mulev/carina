import 'package:flutter/material.dart';

import '../design_system/components/button.dart';
import '../design_system/components/icon_button.dart';
import '../design_system/components/toast.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// Fires a chosen number of toasts so stacking and safe-area behaviour can be
/// inspected on a device.
class CarinaFireToastsPanel extends StatefulWidget {
  /// Creates the panel, starting at two toasts.
  const CarinaFireToastsPanel({super.key});

  @override
  State<CarinaFireToastsPanel> createState() => _CarinaFireToastsPanelState();
}

class _CarinaFireToastsPanelState extends State<CarinaFireToastsPanel> {
  int _count = 2;

  void _fire() {
    final count = _count;
    Navigator.pop(context);
    for (var i = 1; i <= count; i++) {
      CarinaToast.show(context, message: 'Debug toast $i of $count');
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(CarinaSpacing.lg),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CarinaIconButton(
              icon: Icons.remove,
              onPressed: _count > 1 ? () => setState(() => _count--) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
              child: Text('$_count', style: CarinaTypography.title2),
            ),
            CarinaIconButton(
              icon: Icons.add,
              onPressed: _count < 5 ? () => setState(() => _count++) : null,
            ),
          ],
        ),
        const SizedBox(height: CarinaSpacing.lg),
        CarinaButton.primary(
          label: 'Fire $_count toast${_count == 1 ? '' : 's'}',
          onPressed: _fire,
        ),
      ],
    ),
  );
}
