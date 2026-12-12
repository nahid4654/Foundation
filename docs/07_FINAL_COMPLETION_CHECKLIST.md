# চূড়ান্ত কাজের তালিকা ও বাস্তব সীমাবদ্ধতা

## Source code-এ প্রস্তুত

- একাধিক Foundation, `ABC-123456` ID validation, QR join flow ও membership application flow
- Pending payment অবস্থা এবং cumulative ৳১০০ জমা হলে membership active করার ledger-linked workflow
- Member/Cashier/President/delegated-admin role surfaces ও foundation-specific Firestore Rules
- নিজের জমা বনাম senior finance roles-এর all-member deposit privacy boundaries
- Deposit/expense aggregate update, void/edit audit path এবং legacy finance summary migration screen
- Project category images, project status, calendar/meeting, in-app notices, group chat text, polls, reports ও PDF print/export screen
- Secret ballots separated from voter receipts; public and secret results hidden until permitted publication
- Poll deadline পার হলে ballot write blocked and UI closed state shown; scheduled status update/publish backend not deployed
- App Check client integration (off by default), Firebase build-time config, Android/Web/iOS CI workflows
- Flutter domain tests এবং Firestore Emulator Rules test suite source

## Firebase / account owner ছাড়া চালু করা যাবে না

1. Firebase project তৈরি, Android/iOS/Web app registration, Authentication providers, Firebase values এবং OAuth IDs
2. Firestore Rules ও indexes বাস্তব Firebase project-এ deploy এবং test accounts দিয়ে verify
3. App Check providers register, request metrics monitor, তারপর owner-approved enforcement
4. Cloud Storage media upload — বর্তমান Firebase policy-তে Blaze billing plan দরকার; বিলিং অনুমতি ছাড়া feature enable করা হয়নি
5. FCM push — trusted server/Cloud Functions sender ও server credential দরকার; client app-এ secret রাখা যাবে না
6. Firestore TTL policy — `messages` collection group-এর `expireAt` field দিয়ে Console/CLI-তে enable করতে হবে
7. SMS MFA — Firebase Authentication with Identity Platform এবং account-level policy setup দরকার; SMS-কে একমাত্র নিরাপত্তা ধাপ করা উচিত নয়
8. Trusted server-side financial ledger, scheduled poll finalization এবং verified President handover/recovery
9. Signed iOS release — Apple Developer account, signing certificate, provisioning profile এবং registered bundle ID

## বাস্তব QA ছাড়া Production বলা যাবে না

- GitHub Actions-এ Flutter analyze/test, Firestore Emulator tests এবং Android/Web/iOS CI green হওয়া
- APK install করে বাস্তব Android device-এ login, QR, all-role access, finance, projects, calendar, notifications, chat ও offline/error behavior পরীক্ষা
- সব স্ক্রিনের screenshot নিয়ে রেফারেন্স ডিজাইনের সঙ্গে visual QA ও overflow/accessibility corrections
- বাংলা PDF-এর জন্য যথাযথ Bengali font embedding এবং printed PDF validation
- Release owner security rules, Firebase billing limits, data backup ও account recovery policy অনুমোদন

এই source package-এ কোনো private service-account key, user-specific OAuth secret বা Firebase project ID hard-code করা হয়নি। এগুলো ছাড়া external service কাজ করবে না—এটাই নিরাপদ নকশা।
