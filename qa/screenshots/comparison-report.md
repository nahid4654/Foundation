# Screenshot comparison report

**Result: BLOCKED — NOT RUN in the current execution environment.**

The reference image is `qa/reference/dashboard_reference.png` (1024 × 1536). The dashboard preview has been adjusted to include the reference-style status row within the green header and rounded screen clipping. Static source checks passed, but no Flutter Web screenshot was captured in this environment.

## Why comparison is blocked

- Flutter SDK and Dart SDK are not installed in this environment.
- The screenshot-capture dependencies (`playwright`, `pixelmatch`, `pngjs`) could not be installed here because package download timed out.
- The GitHub Actions visual workflow has not yet been run against a connected repository.

## Required next verification

Run `.github/workflows/visual-qa.yml` from GitHub Actions. Review the generated `dashboard-reference-viewport.png`, both responsive screenshots, `dashboard-diff.png`, and browser error report. The workflow fails when pixel difference exceeds 20%. A difference below 20% still requires human inspection before status can be changed to `PASSED`.

Only the dashboard currently has a full-resolution single-screen reference. Other available page references are collages, so page-by-page pixel comparison is not yet possible for those screens.
