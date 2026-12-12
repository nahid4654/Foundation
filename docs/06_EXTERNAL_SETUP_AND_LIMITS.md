# বাহ্যিক সেটআপ, নিরাপত্তা ও খরচের সীমা

এই ফাইলটি সেই কাজগুলোর তালিকা, যেগুলো সোর্স কোডে প্রস্তুত করা যায় কিন্তু Firebase/Google account-এর মালিকের কনসোল সেটআপ, billing decision বা credentials ছাড়া সম্পূর্ণ চালু করা যায় না। কোনো service-account key, OAuth secret বা Firebase project identifier এই repository-তে hard-code করা হবে না।

## 1. Firebase App Check

Client integration `firebase_app_check` ব্যবহার করে যোগ করা হয়েছে। ডিফল্টে App Check বন্ধ থাকে, যাতে Firebase Console-এ register না করা অ্যাপের login/data access অকারণে বন্ধ না হয়।

চালু করার আগে:

1. Firebase Console → Security → App Check → Apps-এ Android, iOS এবং Web app register করুন।
2. Android-এর জন্য Play Integrity, iOS-এর জন্য App Attest (প্রয়োজনে DeviceCheck fallback), Web-এর জন্য reCAPTCHA v3 configure করুন।
3. Debug build চালালে App Check debug token Firebase Console-এ register করুন।
4. প্রথমে metrics monitor করুন; সব legitimate app version token পাঠাচ্ছে নিশ্চিত হওয়ার আগে enforcement চালু করবেন না।
5. GitHub Actions Secrets-এ `FIREBASE_APP_CHECK_ENABLED=true` দিন। Web build-এ `FIREBASE_RECAPTCHA_V3_SITE_KEY`-ও দিতে হবে।

Android release build-এ Play Integrity ব্যবহৃত হবে; debug build-এ debug provider। App Check client code token পাঠায়, কিন্তু Firebase Console-এ app register/enforcement policy owner-কেই configure করতে হবে।

Official instructions: https://firebase.google.com/docs/app-check/flutter/default-providers

## 2. Cloud Storage — billable plan decision

চ্যাটে ছবি/ডকুমেন্ট এবং খরচের একাধিক ছবি upload করতে Cloud Storage for Firebase দরকার। Firebase-এর বর্তমান নির্দেশনা অনুযায়ী Cloud Storage for Firebase ব্যবহার করতে Blaze pay-as-you-go plan প্রয়োজন; Spark plan-এ Storage bucket access নেই। তাই বাজেটের অনুমতি ছাড়া এই source-এ Storage dependency বা upload UI বাধ্যতামূলক করা হয়নি।

Official billing requirement: https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024

## 3. Push notification

নোটিশ ও ইন-অ্যাপ তথ্য Firestore-এ থাকে। Background push নিরাপদে পাঠাতে trusted sender (Cloud Functions বা নিজস্ব server) থেকে FCM HTTP v1 ব্যবহার করতে হবে। Firebase server credentials APK-তে রাখা যাবে না; client থেকে অন্য ব্যবহারকারীর ডিভাইসে সরাসরি push পাঠানোর ব্যবস্থা করা হয়নি।

## 4. MFA ও গুরুত্বপূর্ণ প্রশাসনিক কাজ

Firebase Flutter-এর SMS multi-factor authentication ব্যবহার করতে Firebase Authentication with Identity Platform enable করতে হয়, email verification, Android SHA-256 / iOS APNs / web domain-ও সেট করতে হয়। এটি Firebase account-এর owner-এর সিদ্ধান্ত; source code-এ অননুমোদিতভাবে MFA চালু হয়েছে এমন দাবি করা হচ্ছে না। SMS OTP-কে একমাত্র শক্তিশালী নিরাপত্তা হিসেবে ধরা যাবে না।

Official instructions: https://firebase.google.com/docs/auth/flutter/multi-factor

## 5. Vote deadlines and publishing

প্রতিটি নতুন ভোটে শেষ তারিখ/সময় বাধ্যতামূলক। Firestore Rules deadline পার হলে নতুন ballot write প্রত্যাখ্যান করে এবং UI ভোট শেষ দেখায়। তবে `status` field-কে সময়মতো server-side `closed` করা ও ফল স্বয়ংক্রিয়ভাবে প্রকাশ করার জন্য scheduled trusted backend দরকার; তা deploy করা হয়নি। এখন সভাপতি ভোট বন্ধ করে ফলাফল প্রকাশ করেন।

## 6. Group message retention

প্রতিটি group message-এ `expireAt` timestamp লেখা হয়। Chat UI-তে মেয়াদ পেরিয়ে যাওয়া message আর দেখানো হয় না। ডেটাবেস থেকে স্বয়ংক্রিয়ভাবে physical deletion করতে Firebase Console → Firestore Database → TTL → Add Policy-তে collection group `messages`, timestamp field `expireAt` দিয়ে TTL enable করতে হবে। TTL deletion তাৎক্ষণিক নয়; expiry timestamp পার হওয়ার পর কিছু সময় ডেটাবেসে থাকতে পারে।

## 7. Financial ledger integrity

বর্তমান client transaction প্রতিটি deposit/expense, foundation aggregate, project aggregate, member finance summary ও audit event একসঙ্গে লেখে। Firestore Rules অনুমোদিত ভূমিকা ও মিল থাকা ledger changes যাচাই করে। তবুও privileged account বা compromised client থেকে আরও শক্তিশালী সুরক্ষার জন্য trusted backend-এ ledger calculation এবং server-side audit স্থানান্তর করা production hardening-এর কাজ। Firebase Console ও billing configuration ছাড়া backend deploy করা হয়নি।

## 8. PDF বাংলা ফন্ট

রিপোর্টে তারিখসীমা, project filter, জমা/খরচের রেকর্ড ও numeric totals আছে। বর্তমান PDF renderer-এ বাংলা TrueType font embed করা হয়নি; তাই PDF headings/record index/date/amount ইংরেজি অক্ষরে প্রকাশিত হয়। বাংলা PDF চাইলে license-compatible Bangla font file এবং font embedding workflow source asset হিসেবে যোগ করে visual QA করতে হবে।

## 9. iOS release toolchain

Firebase Flutter BoM 5.2.0-এর সঙ্গে মেলানো হয়েছে; Android Firebase App Check plugin-এর minSdk 24 দরকার। Firebase Apple SDK 13-এর জন্য iOS deployment target কমপক্ষে 15.0 এবং Xcode 26.2+ প্রয়োজন। CI workflow iOS 15.0 target সেট করে unsigned compile check চালায়; signed IPA বা App Store release তৈরির জন্য Apple Developer account, certificate, provisioning profile ও bundle registration দরকার।

Official prerequisites: https://firebase.google.com/docs/ios/setup

## 10. President handover

সভাপতি successor nominate করতে পারেন। Nomination নিজে authority transfer নয়। প্রকৃত handover/recovery-তে বর্তমান account-এর পুনঃপ্রমাণীকরণ, successor-এর acceptance, সব mirror documents-এর atomic update, audit log এবং account recovery policy দরকার। Firebase account owner ও trusted recovery channel না থাকলে source-only code থেকে secure handover সম্পন্ন বলে দাবি করা যাবে না।

## 11. Release gate

বাস্তব ব্যবহার শুরুর আগে অবশ্যই:

- Firebase project values ও auth providers configure করতে হবে।
- Firestore rules ও indexes deploy করতে হবে।
- App Check app registration এবং metrics যাচাই করতে হবে।
- GitHub Actions-এ `flutter analyze`, `flutter test`, Firestore Emulator tests ও release APK build green করতে হবে।
- President, cashier, delegated admins, active member, pending-payment member ও suspended member test accounts দিয়ে role matrix যাচাই করতে হবে।
- Real Android device-এ cold start, login, QR, image viewport, text overflow, offline/error handling, back navigation এবং financial transactions পরীক্ষা করতে হবে।

এই environment-এ Flutter/Dart SDK ও external network access না থাকায় এসব runtime/release checks এখানে pass করানো হয়নি।
