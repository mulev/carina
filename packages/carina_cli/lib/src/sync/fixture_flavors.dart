/// The two product flavors carina's integration rig needs an app to declare.
///
/// They differ in one thing only: `pubspec.yaml` gates the integration-test
/// fixtures on [fixtureFlavor], so a [storeFlavor] build is the build the app
/// shipped before any flavor existed. The pair is two rather than one because
/// Gradle stops emitting a flavorless variant the moment a single flavor
/// exists — with `fixtures` alone, a store build would either have no task to
/// run or would carry the test data.
library;

/// The flavor a store build, and a store screenshot, comes from.
const String storeFlavor = 'prod';

/// The flavor the integration-test fixtures are gated on.
const String fixtureFlavor = 'fixtures';

/// Both flavors, in the order they are declared.
const List<String> integrationFlavors = [storeFlavor, fixtureFlavor];
