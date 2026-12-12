# ধাপ ৫ — যাচাই, রিলিজ ও ফোন থেকে APK তৈরি

## বর্তমান যাচাই অবস্থা

| পরীক্ষা | বর্তমান অবস্থা |
|---|---|
| JSON configuration parse | source package check-এ পাস |
| YAML workflow/pubspec parse | source package check-এ পাস |
| Security test JavaScript syntax (`node --check`) | source package check-এ পাস |
| Dart/Flutter static analysis | এই container-এ Flutter/Dart SDK নেই; চালানো যায়নি |
| Flutter unit tests | SDK নেই; GitHub Actions-এ চালানোর workflow আছে |
| Firestore Emulator Rules tests | npm dependency install-এর জন্য নেটওয়ার্ক প্রয়োজন; GitHub Actions-এ workflow আছে |
| Android release APK | এখানে build করা যায়নি; GitHub Actions workflow আছে; workflow generated Gradle-এ minSdk 24 স্থির করে |
| Web release build | আলাদা GitHub Actions workflow যোগ করা হয়েছে |
| iOS no-code-sign compile | macOS GitHub runner workflow যোগ করা হয়েছে; signed IPA নয় |
| বাস্তব ফোনে visual QA | APK install/run না হওয়ায় এখনো করা যায়নি |

কোনো compile/test/visual pass-এর দাবি করা হচ্ছে না যেখানে বাস্তবে সেটি চালানো হয়নি।

## Android build workflow

`.github/workflows/android-apk.yml` GitHub Actions-এ Flutter stable setup, Android minSdk 24, `flutter pub get`, `flutter analyze`, `flutter test` এবং Android release APK build করে। সফল হলে `foundation-manager-android-apk` নামে artifact পাওয়া যাবে। Firebase secrets না দিলে APK-তে নিরাপদ setup screen দেখাবে, Firebase login/data কাজ করবে না।

## Web ও iOS compile workflow

`.github/workflows/cross-platform-builds.yml` Web release bundle এবং iOS no-code-sign app compile করে। Web artifact deploy করা website নয়; hosting ও Firebase web configuration আলাদা করতে হবে। iOS artifact signed IPA নয়; App Store/TestFlight বা iPhone-এ install করার জন্য Apple signing certificate, provisioning profile এবং bundle configuration প্রয়োজন।

## Firebase GitHub Secrets

নিজের Firebase project তৈরি করে Android app register করার পর Repository → Settings → Secrets and variables → Actions-এ নিচের মানগুলো যোগ করতে হবে:

- `FIREBASE_API_KEY`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_STORAGE_BUCKET` (Storage ব্যবহার না করলেও Firebase project setting থেকে মান দিতে পারেন; optional)
- `FIREBASE_ANDROID_APP_ID`
- `FIREBASE_GOOGLE_CLIENT_ID` — iOS Google OAuth client ID; `FIREBASE_GOOGLE_SERVER_CLIENT_ID` — Android/server OAuth Web client ID।
- App Check চালু করলে: `FIREBASE_APP_CHECK_ENABLED=true` এবং Web-এর জন্য `FIREBASE_RECAPTCHA_V3_SITE_KEY`।
- Web/iOS build-এর Firebase app identifier দরকার হলে: `FIREBASE_WEB_APP_ID`, `FIREBASE_IOS_APP_ID`; Web-এর `FIREBASE_AUTH_DOMAIN` ও iOS-এর `FIREBASE_IOS_BUNDLE_ID`-ও যোগ করুন। iOS compile workflow Xcode 26.2+ যাচাই করে, Swift Package Manager ব্যবহার করে এবং deployment target 15.0 করে; signed iOS distribution-এর জন্য Apple signing assets আলাদাভাবে প্রয়োজন।

API key app configuration; service-account/private server key কখনো APK-তে বা repository-তে যোগ করবেন না। Google Sign-In-এর জন্য Firebase Console-এ Google provider enable, Android SHA-1/SHA-256 fingerprint এবং OAuth Web client ID configure করতে হবে।

## Firestore Rules ও Indexes

`firestore.rules` এবং `firestore.indexes.json` একই Firebase project-এ review করে deploy করতে হবে। deploy command:

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

Rules প্রকাশের আগে President, Cashier, delegated admin, ordinary member, pending-payment এবং suspended member test account দিয়ে access পরীক্ষা করুন।

## Android ফোন থেকেই source upload ও APK তৈরি

কম্পিউটার ছাড়াই GitHub website/app ব্যবহার করা যায়। ZIP ফোনের Files/File Manager দিয়ে extract করে repository-র root-এ ভেতরের project files upload করুন। শুধু ZIP ফাইল repository-তে রাখলে workflow source project খুঁজে পাবে না। Root-এ `pubspec.yaml`, `lib/`, `assets/`, `firestore.rules`, `security-tests/` এবং `.github/workflows/` থাকতে হবে।

যদি Android file picker hidden `.github` folder না দেখায়, GitHub website-এ **Add file → Create new file** দিয়ে `.github/workflows/android-apk.yml` path তৈরি করা যায়; তবে অন্যান্য source folders-ও repository root-এ upload করতে হবে।

তারপর GitHub-এর **Actions** tab → **Build Android APK** → **Run workflow** নির্বাচন করুন। সফল হলে workflow run খুলে Artifacts থেকে `foundation-manager-android-apk` download করুন। APK install করার সময় Android security prompt অনুযায়ী অনুমতি দিন।

## Dashboard screenshot comparison

`qa/reference/dashboard_reference.png`-এর মাপ 1024×1536। `UI_PREVIEW=true` মোডে একই production dashboard widget tree, demo-only profile data এবং local asset ব্যবহার করে reference ratio (430×645 CSS pixels, DPR 1024/430), 393×852 ও 360×800 viewport capture করা হয়। `test/dashboard_visual_preview_test.dart` 430×645, 393×852 ও 360×800 লজিক্যাল viewport-এ dashboard widget build ও overflow যাচাই করে। `qa/capture_visual_qa.mjs` pixel-diff image এবং report তৈরি করে।

**বর্তমান ফলাফল: BLOCKED — NOT RUN / NOT PASSED।** এই chat execution environment-এ Flutter ও Dart SDK নেই এবং এখান থেকে SDK download করা যায়নি। তাই এই turn-এ Flutter Web build, Chromium screenshot capture বা pixel comparison চালানো হয়নি। `.github/workflows/visual-qa.yml` এখন web platform folder তৈরি করে, Noto Bengali font fallback install করে, analyzer/tests/build চালিয়ে screenshot artifacts তৈরি করবে। Workflow artifact তৈরি হওয়া মানেই visual pass নয়; `dashboard-diff.png` ও তিনটি viewport screenshot মানুষের চোখে পরীক্ষা করে তবেই report-এ `PASSED` লেখা যাবে।

নোট: এই repository-তে বর্তমানে একটি পূর্ণ resolution-এর dashboard screenshot reference রয়েছে। অন্য পেজের জন্য থাকা AI-generated screen collages আলাদা, নির্ভরযোগ্য single-page reference capture নয়; তাই ওই পেজগুলোর pixel-by-pixel pass দাবি করা হচ্ছে না।

## বাস্তব ডিভাইস QA checklist

- cold start, email/password login, password reset, Google sign-in, logout
- একই ব্যবহারকারীর একাধিক foundation, foundation switch, unique ID, QR scan
- application, approval, pending-payment view, cumulative ৳100 activation
- President, Cashier, delegated admin, ordinary member, pending-payment ও suspended role access
- deposit add/edit, expense create/edit/void, ledger aggregate consistency, audit log
- ordinary member report-এ aggregate-only view; President/Cashier report-এ date-range ledger view
- project create/close, project image category, calendar date selection, meeting notices
- group chat enable/disable, message expiry এবং Firestore TTL policy
- public/secret vote, close/publish, one-vote receipt
- Bangla text overflow, keyboard overlap, tap targets, loading/error/empty states
- low-speed/offline handling ও Firebase permission-denied messages

## Production release gate — এখনো প্রয়োজন

- বাস্তব Firebase project, Authentication providers, rules/index deployment ও platform app identifiers।
- GitHub Actions-এ Flutter analyze/test, Rules Emulator tests, Android/Web/iOS compile workflows সব green হওয়া।
- বাস্তব Android device-এ install, login, navigation, account roles, finance এবং UI visual review।
- App Check provider setup ও production metrics monitor করার পর enforcement।
- Push notification-এর trusted sender, Cloud Storage media upload (Blaze billing plan অনুমোদনসহ), বাস্তব MFA policy ও recovery workflow—এসব account/service configuration ও খরচের সিদ্ধান্তের ওপর নির্ভরশীল।
- Trusted server ledger, signed iOS release, domain/hosting ও secure President handover-এর production implementation।

এই environment-এ Flutter/Dart SDK, Android/iOS toolchain এবং external network dependency install না থাকায় runtime/release checks এখানে pass করানো হয়নি।
