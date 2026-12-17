package com.ayureze.ayureze;

import androidx.test.rule.ActivityTestRule;
import dev.flutter.plugins.integration_test.FlutterTestRunner;
import org.junit.Rule;
import org.junit.runner.RunWith;

/**
 * Runs the Dart journeys in integration_test/ (the file passed as
 * -Ptarget when the app APK is built) inside MainActivity, so Firebase
 * Test Lab or `./gradlew connectedAndroidTest` reports each Dart test.
 */
@RunWith(FlutterTestRunner.class)
public class MainActivityTest {
  @Rule
  public ActivityTestRule<MainActivity> rule =
      new ActivityTestRule<>(MainActivity.class, true, false);
}
