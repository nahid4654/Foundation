# ধাপ ২ ও ৩ — UI বাস্তবায়নের অবস্থা

এই নথি কোডে থাকা স্ক্রিন ও প্রবাহের যাচাই তালিকা। এটি Production readiness বা end-to-end test pass-এর ঘোষণা নয়।

## ধাপ ২: স্বাগত থেকে সদস্যপদ

- [x] স্বাগত পেজ
- [x] ইমেইল/পাসওয়ার্ড লগইন ও রেজিস্ট্রেশন UI
- [x] Google লগইন UI
- [x] আমার ফাউন্ডেশনসমূহ
- [x] ID/নাম দিয়ে খোঁজা
- [x] QR স্ক্যানার ও Foundation ID যাচাই
- [x] ফাউন্ডেশন পরিচিতি ও QR প্রদর্শন
- [x] সদস্য আবেদন ফর্ম (Google অ্যাকাউন্টে ছবি থাকলে সেটি প্রোফাইলে বহন হয়)
- [x] আবেদন পাঠানোর পর নিশ্চিতকরণ স্ক্রিন
- [x] সভাপতি/অনুমোদিত সদস্য-পরিচালকের আবেদন তালিকা
- [x] অনুমোদনের পরে `pending_payment` অবস্থা
- [x] ৳১০০ পূর্ণ হলে `active`-এ উন্নীত করার হিসাব-প্রবাহ
- [x] `pending_payment` অবস্থায় হোম ও নিজের জমার সীমিত নেভিগেশন

## ধাপ ৩: সক্রিয় সদস্যের পেজ

- [x] ভূমিকা-অনুযায়ী ড্যাশবোর্ড
- [x] সদস্য তালিকা ও সদস্যের বিস্তারিত
- [x] আমার প্রোফাইল
- [x] জমা ও খরচের হিসাব
- [x] প্রকল্প তালিকা, প্রকল্প তৈরি/সম্পাদনা/বিস্তারিত
- [x] প্রকল্পের জন্য চার শ্রেণির অফলাইন ছবি
- [x] ক্যালেন্ডার ও মিটিং
- [x] নোটিশ বোর্ড ও নোটিশ তৈরি
- [x] গ্রুপ তালিকা ও টেক্সট চ্যাট UI
- [x] ভোট ও ভোটের বিস্তারিত
- [x] রিপোর্ট পেজ: সাধারণ সদস্যের জন্য aggregate-only view; President/Cashier-এর জন্য date-range/project-filtered ledger view ও PDF export
- [x] আরও মেনু
- [x] সভাপতির সেটিংস, পদ/অনুমতি ও প্রশাসনিক কাজের পেজ
- [x] ভূমিকা-অনুযায়ী নিচের নেভিগেশন ও `+` অ্যাকশন

## এই ধাপগুলোর সীমা
- এগুলো হলো UI, স্ক্রিন ম্যাপ এবং বিদ্যমান Firebase-সংযুক্ত ফ্লোর প্রাথমিক বাস্তবায়ন।
- ঐচ্ছিক প্রোফাইল ছবি/নথি আপলোড, push notification, পূর্ণ বাংলা PDF, লাইভ presence, এবং সব আর্থিক audit workflow এই ধাপের সম্পূর্ণ অংশ নয়।
- Flutter/Dart SDK অনুপস্থিত থাকায় এই পরিবেশে `flutter analyze`, `flutter test`, Android APK build বা বাস্তব ডিভাইসে visual QA চালানো যায়নি।


## ধাপ ৪: ভূমিকা ও নিরাপত্তা (source-level implementation)

- [x] President-only role assignment; admin cannot self-elevate or appoint another admin
- [x] Role/status/additional-role mirrors are written atomically to member, directory and user-membership documents
- [x] Member count changes are bound to the corresponding application approval or President-led status transition
- [x] Profile edits use a member request and manager review rather than direct self-editing
- [x] Foundation-specific role and permission checks in Firestore Rules
- [x] Private profile and member directory separated
- [x] Private member finance summary in `memberFinances/{uid}`
- [x] Ordinary member can read only their own deposit rows
- [x] Cashier/President can read all deposit rows; finance-only admin reads summary only
- [x] ৳১০০ activation tied to a valid deposit ledger entry and synchronized membership documents
- [x] Finance add/edit audit record stored in the same transaction
- [x] Audit logs immutable; notices and group records cannot be hard-deleted
- [x] Anonymous secret ballots separated from private voter receipts
- [x] One-vote receipt and secret result publication/retry flow
- [x] Foundation pause, successor nomination, member-exit review controls
- [x] President-only legacy member finance-summary migration action
- [x] Optional Firebase App Check client initialization and build configuration (Console registration/enforcement still owner-managed)
- [ ] Production trusted-backend ledger, Identity Platform MFA policy, App Check enforcement, and verified President handover still require Firebase owner setup and backend/security work

## ধাপ ৫: QA / release workflow

- [x] JSON/YAML parse checks
- [x] JavaScript security test syntax check after atomic role-mirror test update
- [x] Dart source bracket/string structure scan
- [x] Security test JavaScript syntax check
- [x] GitHub Actions workflow for Flutter analyze/test and Android release APK
- [x] GitHub Actions workflow for Firestore Emulator Security Rules tests
- [ ] Flutter analyze/test executed in this environment (SDK unavailable)
- [ ] Firestore Emulator tests executed in this environment (dependency installation timed out)
- [ ] Android APK built and installed on a real device
- [ ] Screenshot-based visual QA against each reference screen

The checkboxes marked incomplete are genuine blockers, not items assumed to have passed.

## অতিরিক্ত release hardening (2026-12-12)

- [x] Flutter 3.44+ iOS Swift Package Manager integration স্পষ্টভাবে enable
- [x] Android CI generated project-এ Firebase App Check-এর জন্য minSdk 24 enforce
- [x] iOS CI-তে Firebase Apple SDK-এর জন্য iOS 15.0 deployment target enforce
- [x] iOS CI-তে Xcode 26.2+ prerequisite check
- [x] iOS CI-তে QR scanner camera-use explanation যোগ
- [x] Firestore Emulator test dependencies exact version pin; Node 22 / Java 25 CI runtime
- [x] Foundation ID এবং foundation-specific role helper-এর জন্য Flutter unit tests যোগ
- [x] Android/Web/iOS CI-তে সংশ্লিষ্ট Firebase `--dart-define` secrets pass করার ব্যবস্থা
- [ ] এই source environment-এ Flutter analyze/test, emulator rules test, Android/Web/iOS build এখনো চালানো যায়নি
