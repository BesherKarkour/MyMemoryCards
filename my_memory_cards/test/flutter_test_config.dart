import 'dart:async';

import 'package:google_fonts/google_fonts.dart';

/// Keep widget tests hermetic: never fetch fonts from the network — fall
/// back to the test-default typeface instead.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
