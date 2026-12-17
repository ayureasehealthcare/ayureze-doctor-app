// On-device journeys for the doctor app: run on a USB phone with
//   flutter test integration_test
// or on Firebase Test Lab with tools/testlab/doctor.sh (docs/TEST_LAB.md).

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'journeys/signed_in.dart';
import 'journeys/signed_out.dart';
import 'support/harness.dart';

void main() {
  binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (loggedInSkipReason != null) {
    // ignore: avoid_print
    print('[journeys] ${loggedInSkipReason!}');
  }

  signedOutJourneys();
  signedInJourneys();

  tearDownAll(resetDevice);
}
