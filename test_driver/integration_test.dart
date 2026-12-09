import 'package:integration_test/integration_test_driver.dart';

/// Driver entrypoint so the integration tests can run via `flutter drive`
/// (which, unlike `flutter test -d chrome`, accepts
/// `--no-web-resources-cdn` — required in sandboxes without internet
/// access to the CanvasKit CDN).
Future<void> main() => integrationDriver();
