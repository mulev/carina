import 'package:carina_cli/src/doctor/doctor_finding.dart';
import 'package:test/test.dart';

void main() {
  group('DoctorFinding', () {
    test('renders an error with its detail and its fix', () {
      const finding = DoctorFinding.error(
        'Android applicationId does not match carina.yaml',
        detail: 'android/app/build.gradle.kts  dev.madbunnies.fablum.beta',
        fix: 'carina sync',
      );

      expect(finding.severity, DoctorSeverity.error);
      expect(
        finding.render(),
        '  ✗ Android applicationId does not match carina.yaml\n'
        '      android/app/build.gradle.kts  dev.madbunnies.fablum.beta\n'
        '      fix: carina sync',
      );
    });

    test('renders a warning with the softer marker', () {
      const finding = DoctorFinding.warning(
        'pubspec.yaml still declares flutter_native_splash',
        detail: 'carina sync writes this block from carina.yaml.',
        fix: 'delete the flutter_native_splash block from pubspec.yaml',
      );

      expect(finding.severity, DoctorSeverity.warning);
      expect(finding.render(), startsWith('  ! pubspec.yaml still declares'));
      expect(
        finding.render(),
        endsWith(
          'fix: delete the flutter_native_splash block from '
          'pubspec.yaml',
        ),
      );
    });

    test('indents every line of a multi-line detail', () {
      const finding = DoctorFinding.error(
        'two values disagree',
        detail: 'carina.yaml  a\nbuild.gradle.kts  b',
        fix: 'carina sync',
      );

      expect(
        finding.render(),
        '  ✗ two values disagree\n'
        '      carina.yaml  a\n'
        '      build.gradle.kts  b\n'
        '      fix: carina sync',
      );
    });

    test('orders errors before warnings', () {
      expect(
        DoctorSeverity.error.index,
        lessThan(DoctorSeverity.warning.index),
      );
    });
  });
}
