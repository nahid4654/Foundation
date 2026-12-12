# Screenshot Visual QA

`reference/dashboard_reference.png` is the dashboard visual target supplied in the design conversation. It is the only single-screen reference with a full-resolution, screen-sized source image in this project. Other supplied designs are collages; they are useful for art direction but are not yet individual page-level reference captures suitable for a reliable pixel comparison.

The Flutter application has an offline dashboard preview entry point:

```bash
flutter build web --release --dart-define=UI_PREVIEW=true
```

The preview renders the production dashboard widgets with fixed fictional demonstration data and bundled project/logo/avatar assets. It does not initialise Firebase and does not read foundation/member records. The preview header includes a simulated status row and rounded outer screen crop to match the supplied reference composition; these are preview-only and do not replace Android/iOS system chrome.

## Screenshot workflow

The `Screenshot Visual QA` GitHub Actions workflow:

1. Creates the Flutter Web platform folder.
2. Installs Noto font fallback for Bengali glyph rendering in Chromium.
3. Runs `flutter analyze` and `flutter test`, including dashboard widget tests at three phone viewport sizes.
4. Builds the offline UI preview.
5. Captures the dashboard at the exact reference aspect ratio and two common Android portrait viewports.
6. Writes a per-pixel difference image and report under `qa/screenshots/`.
7. Uploads the screenshots and diff report as an Actions artifact.

The workflow rejects a pixel-difference ratio above 20%. A ratio below that threshold is still not, by itself, a visual pass. Human review must inspect Bengali shaping, typography, image crop, alignment, card dimensions, spacing, navigation placement, responsive overflow and browser/runtime errors. The script deliberately writes `REVIEW REQUIRED`, not `PASSED`, until that review is completed.

## Current local status

A current-run record is kept in `qa/screenshots/comparison-report.md`. It intentionally says `BLOCKED — NOT RUN` until a real Flutter render and browser capture exists.

This container does not include Flutter/Dart or Android SDK and cannot download the SDK. Therefore no real Flutter render could be captured in this chat environment. The screenshot workflow is prepared to run on GitHub Actions, but it has not yet run against the user's repository. Do not treat the current screenshot comparison as passed.

## Manual reviewer sign-off

After the workflow completes, inspect the `foundation-manager-visual-qa` artifact. Review all three screenshots and `dashboard-diff.png`. If any visual issue remains, update the Flutter widget and rerun the workflow. Only a reviewer who has inspected the rendered captures may change the report status to `PASSED`.
