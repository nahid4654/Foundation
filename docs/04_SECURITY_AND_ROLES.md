# ধাপ ৪ — ভূমিকা, অনুমতি ও ডেটা সুরক্ষা

এই ডকুমেন্টটি বর্তমান Firestore rules এবং ক্লায়েন্টের অনুমতি-নিয়ন্ত্রণের নকশা বোঝায়। এটি স্বাধীন security audit বা production certification নয়।

## ভূমিকা ও অনুমতি

| ভূমিকা / অনুমতি | কাজ | সীমা |
|---|---|---|
| সভাপতি | সব প্রশাসনিক কাজ, সদস্য অনুমোদন, পদ/অনুমতি, প্রকল্প, মিটিং, ভোট, ফিচার সেটিংস | নিজের account থেকে নিজেকে সরাসরি অন্য সভাপতি করা যায় না |
| ক্যাশিয়ার | সব সদস্যের জমার রেকর্ড দেখা, জমা/খরচ পরিচালনা | প্রকল্প তৈরি/বন্ধ, পদ নিয়োগ বা ফাউন্ডেশন সেটিংস নয় |
| সদস্য-পরিচালনা অনুমতি | সদস্য আবেদন পর্যালোচনা ও অনুমোদন | নতুন অ্যাডমিন/সভাপতি নিয়োগ বা নিজের permission বাড়ানো যায় না |
| আর্থিক অনুমতি | আর্থিক সারাংশ দেখা এবং অনুমোদিত জমা যোগ | অন্য সদস্যের ব্যক্তিগত প্রোফাইল বা অন্যদের ব্যক্তিগত deposit history নয় |
| নোটিশ অনুমতি | নোটিশ তৈরি/সম্পাদনা | পুরোনো নোটিশ মুছে ফেলা নয় |
| Audit log অনুমতি | কার্যক্রমের ইতিহাস দেখা | লগ পরিবর্তন/মুছে ফেলা নয় |
| সাধারণ সদস্য | নিজের প্রোফাইল, নিজের জমা, সাধারণ প্রকল্প/নোটিশ/মিটিং/গ্রুপ/ভোট | অন্যের ব্যক্তিগত জমা ও প্রোফাইল নয় |

একজন ব্যক্তি একই ফাউন্ডেশনে একাধিক অতিরিক্ত পদ পেতে পারেন। একই অ্যাকাউন্ট অন্য ফাউন্ডেশনে ভিন্ন পদে থাকতে পারে। অনুমতি `foundationId` অনুযায়ী আলাদা থাকে।

## ব্যক্তিগত তথ্য ও আর্থিক গোপনীয়তা

- `members/{uid}`-এ ব্যক্তিগত সদস্য তথ্য, ভূমিকা ও permission থাকে। সাধারণ সদস্য কেবল নিজের রেকর্ড পড়তে পারেন। সদস্য-পরিচালক ও সভাপতি নির্দিষ্ট প্রশাসনিক কাজের জন্য অন্য সদস্যের private profile পড়তে পারেন।
- `memberDirectory/{uid}`-এ কেবল সদস্য তালিকার জন্য প্রয়োজনীয় নাম, পদ ও অবস্থা থাকে।
- `memberFinances/{uid}`-এ প্রত্যেক সদস্যের ব্যক্তিগত জমার মোট ও সদস্যপদ অবস্থা আলাদা রাখা হয়। ব্যক্তি নিজেরটি; সভাপতি/ক্যাশিয়ার সব; `manageFinance` অনুমতিপ্রাপ্ত ব্যক্তি নির্দিষ্ট UID-র আর্থিক সারাংশ পড়তে পারেন। এই permission ব্যক্তিগত ফোন/ঠিকানা/ইমেইল উন্মুক্ত করে না।
- `deposits/{entryId}`-এ সাধারণ সদস্য কেবল নিজের জমা দেখতে পারেন। সভাপতি ও ক্যাশিয়ার সব জমার বিস্তারিত দেখতে পারেন।
- ফাউন্ডেশনের aggregate জমা/খরচ/ব্যালেন্স পরিবর্তন একই transaction-এ সংশ্লিষ্ট ledger entry-এর সঙ্গে মিলিয়ে Security Rules যাচাই করে।

## হিসাবের নিয়ন্ত্রণ

- জমা যোগের জন্য অর্থ পরিচালনার অনুমতি লাগে এবং সদস্য সক্রিয় বা `pending_payment` হতে হবে।
- ৳১০০ পূর্ণ হলে একই transaction-এ member, private finance summary, member directory ও user membership সক্রিয় হয়।
- ভুল জমার রেকর্ড নির্ধারিত সময়/ভূমিকার নিয়মে সম্পাদনা হয়; সম্পাদনার কারণ ও audit event সংরক্ষিত থাকে।
- খরচ যোগ/সম্পাদনা সভাপতি ও ক্যাশিয়ারের জন্য। Firestore-এ ledger record hard-delete বন্ধ; void/soft-cancel প্যাটার্ন ব্যবহার করার নিয়ম আছে।
- নতুন জমা/খরচের audit log একই transaction-এ যোগ করা হয়। Audit logs update/delete নিষিদ্ধ।
- এই অ্যাপ টাকা পাঠায়/গ্রহণ করে না। এটি কেবল অভ্যন্তরীণ হিসাব রাখে।

## গোপন ভোট

- প্রতিটি ভোটে এক সদস্য একবার অংশ নিতে পারেন।
- ভোটের পরিচয় `receipts/{uid}`-এ ব্যক্তিগতভাবে রাখা হয়; কোন বিকল্পে ভোট দিয়েছেন তা `ballots/{randomId}`-এ আলাদাভাবে, ভোটদাতার UID ছাড়া রাখা হয়।
- সদস্য কেবল নিজের receipt পড়তে পারেন; receipt collection list নিষিদ্ধ।
- গোপন ব্যালট খোলা অবস্থায় কেউ পড়তে পারে না। ভোট বন্ধ হওয়ার পর সভাপতি ব্যালট পড়ে ফলাফল প্রকাশ করতে পারেন; সাধারণ সদস্য প্রকাশের আগে ফলাফল দেখতে পারেন না।
- প্রকাশ্য ভোটের ব্যালটও সভাপতি ভোট বন্ধ ও ফল প্রকাশ করার আগে সদস্যদের কাছে পাঠযোগ্য নয়।
- প্রতিটি ভোটে `endAt` deadline বাধ্যতামূলক; Firestore Rules `request.time < endAt` না হলে নতুন ballot প্রত্যাখ্যান করে। deadline পেরোলে UI-তে ভোট শেষ দেখায়। ডেটাবেসে status স্বয়ংক্রিয়ভাবে বদলানো/স্বয়ংক্রিয় ফল প্রকাশের জন্য scheduled trusted backend এখনও দরকার।
- ভোট বন্ধ হওয়ার পর ফলাফল প্রকাশে কোনো সাময়িক ব্যর্থতা হলে সভাপতি একই ব্যালট থেকে আবার ফলাফল প্রকাশের চেষ্টা করতে পারবেন।

## সদস্য ও ফাউন্ডেশন নিয়ন্ত্রণ

- অ্যাডমিন নিজের permission বাড়াতে বা আরেক অ্যাডমিন নিয়োগ করতে পারেন না; পদ ও permissions সভাপতি নির্ধারণ করেন।
- পদ, অতিরিক্ত পদ ও সদস্য-অবস্থা পরিবর্তন private member, public directory ও user membership mirror-এ একই Firestore atomic write-এ সংরক্ষিত হতে হয়; একক ডকুমেন্ট বদলে পদ/অবস্থা পাল্টানো Rules প্রত্যাখ্যান করে।
- সদস্যসংখ্যা ইচ্ছামতো সম্পাদনা করা যায় না; অনুমোদিত নতুন আবেদন বা সভাপতির বৈধ সদস্য-অবস্থা পরিবর্তনের transaction-এর সঙ্গে মিল থাকতে হয়।
- সদস্য নিজের ফোন/ঠিকানা/যোগাযোগের লিংক সরাসরি বদলাতে পারেন না; change request পাঠান, তারপর সভাপতি বা সদস্য-পরিচালক অনুমোদন করলে তথ্য আপডেট হয়।
- সভাপতি ছাড়া অন্য কেউ সভাপতির পদ দিতে পারেন না। UI-তে সভাপতিকে নিজের পদ পরিবর্তনের তালিকা থেকে বাদ রাখা হয়েছে; Firestore Rules-এও নিজেকে পরিবর্তনের write আটকানো আছে।
- সদস্য নিষ্ক্রিয়/পুনরায় সক্রিয়/সরানোর কার্যক্রমে পুরোনো আর্থিক রেকর্ড রাখা হয়; রেকর্ড hard-delete হয় না।
- সদস্যপদ ছাড়ার আবেদন সভাপতি পর্যালোচনা করেন।
- সভাপতি ফাউন্ডেশন সাময়িক pause করতে পারেন; non-president ব্যবহারকারীর shell-এ pause screen দেখানো হয়।
- উত্তরসূরি মনোনয়ন সংরক্ষণ করা যায়; কিন্তু পূর্ণ account handover / identity verification workflow এখনো নেই।

## পুরোনো ডেটার একবারের মাইগ্রেশন

নতুন `memberFinances/{uid}` collection আগের ডেটাবেসে না থাকলে সভাপতি **Admin Settings → পুরোনো সদস্যের আর্থিক তথ্য প্রস্তুত** চালাতে পারবেন। এটি পুরোনো private member record-এর `depositedTotal` ও `status` কপি করে। টাকা, deposit ledger বা মূল সদস্যের history পরিবর্তন করে না। মাইগ্রেশন idempotent: আগে থেকে finance summary থাকলে সেটি overwrite করে না।

## Security Rules test coverage

`security-tests/firestore.rules.test.js`-এ নিচের কেসগুলো পরীক্ষা করার জন্য লেখা আছে:

- নিজের deposit row পড়া, অন্যেরটি পড়তে না পারা
- Finance-only admin-এর আর্থিক সারাংশ পড়া, কিন্তু private profile পড়তে না পারা
- President-এর প্রথম foundation/member/finance-summary creation transaction
- পুরোনো financial summary migration-এ বিদ্যমান member total-এর সঙ্গে মিল বাধ্যতামূলক
- সাধারণ সদস্যের aggregate balance বা expense tampering বন্ধ
- Cashier expense দিতে পারেন, project তৈরি করতে পারেন না
- President ছাড়া role assignment বন্ধ এবং member/directory/membership mirror atomically update
- memberCount tampering, member-status transition ও profile-change approval bundle
- delegated member manager pending application review-এ সীমাবদ্ধ
- গোপন ভোটের anonymous ballot ও একবার ভোট
- notice/group/audit record hard delete/update বন্ধ

এই টেস্টগুলো source-এ যুক্ত। এই কাজের পরিবেশে npm package install network timeout হওয়ায় Firestore Emulator-এ টেস্ট execute করা যায়নি। GitHub Actions workflow `.github/workflows/firestore-security-tests.yml`-এ এগুলো রান করার ব্যবস্থা আছে।

## Production-এ যাওয়ার আগে আবশ্যক

- App Check, MFA/strong admin authentication এবং server-side audit.
- Cloud Functions বা trusted backend থেকে ledger/balance calculation; client-only elevated writes-এর উপর এককভাবে নির্ভর করা যাবে না।
- Storage rules এবং media upload flow, push notification, secure President handover.
- independent Firebase Rules review ও বাস্তব test accounts দিয়ে permission matrix পরীক্ষা।
