# Foundation Management App — Merged GitHub Source

এই ZIP-এ আপলোড করা পাঁচটি ZIP-এর মধ্যে থাকা Foundation অ্যাপের সোর্স ফাইলগুলো একত্র করা হয়েছে। মূল Flutter project files সরাসরি repository root-এ রাখা হয়েছে।

## GitHub-এ আপলোড
1. এই ZIP Extract করুন।
2. Extract করা ফোল্ডারের **ভেতরের সব ফাইল ও ফোল্ডার** আপনার `Foundation` repository-এর root-এ upload করুন; ZIP ফাইলটিকে একা upload করবেন না।
3. নিশ্চিত করুন root-এ `pubspec.yaml`, `lib/`, `assets/`, `firestore.rules`, `firebase.json`, `security-tests/` এবং `.github/workflows/` আছে।
4. GitHub Actions tab খুলে workflow-গুলো চালান। Android build-এর জন্য `.github/workflows/android-apk.yml` ব্যবহার করুন।
5. Firebase login ও live data চালু করতে `docs/05_RELEASE_AND_QA.md` এবং `docs/06_EXTERNAL_SETUP_AND_LIMITS.md` অনুযায়ী নিজের Firebase project ও GitHub Actions secrets configure করতে হবে।

## প্যাকেজের গঠন
- `lib/`, `assets/`, `pubspec.yaml` — Flutter source
- `firestore.rules`, `firestore.indexes.json`, `security-tests/` — database rules ও security test source
- `.github/workflows/` — Android, cross-platform build, Firestore rules test এবং visual QA workflows
- `docs/` — screen map, design, implementation status, security, release instructions, completion checklist ও requirements
- `qa/` — dashboard reference image, screenshot capture script এবং comparison report
- `preview/index.html` — আগের static web preview (এটি Flutter app নয়)

## বাস্তব অবস্থা
এই merged ZIP-এ আগের static preview-এর চেয়ে অনেক বেশি Flutter source ও QA assets আছে। তবে এটিকে পরীক্ষিত/production-ready বলা হচ্ছে না। `docs/03_IMPLEMENTATION_STATUS.md`, `docs/05_RELEASE_AND_QA.md`, `docs/07_FINAL_COMPLETION_CHECKLIST.md`-এ অসম্পূর্ণ কাজ ও test blockers স্পষ্ট লেখা আছে। Flutter SDK না থাকায় আগের package-এ Flutter analyze/test ও APK build সম্পন্ন হয়নি; Firebase owner setup-ও প্রয়োজন।

## সতর্কতা
কোনো Firebase service account/private key যোগ করবেন না। Firebase config ও OAuth values GitHub Actions Secrets-এ রাখুন। `.github` folder hidden দেখালে GitHub upload-এর সময় সেটি বাদ পড়েছে কি না যাচাই করুন।
