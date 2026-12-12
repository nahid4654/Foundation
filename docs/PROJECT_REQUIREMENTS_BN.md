# ফাউন্ডেশন ম্যানেজমেন্ট অ্যাপ — প্রয়োজনীয়তা ও কার্যপ্রবাহ

এই নথি আগের আলোচনায় ব্যবহারকারী যে চাহিদাগুলো জানিয়েছেন, সেগুলো একত্র করেছে। এটি requirement document; এখানে লেখা ফিচারগুলোকে ইতিমধ্যে কোড করা হয়েছে বলে ধরে নেওয়া যাবে না।

## ১. পণ্য ও প্ল্যাটফর্ম
- একটি অ্যাকাউন্ট একাধিক স্বতন্ত্র ফাউন্ডেশনে যুক্ত হতে পারবে।
- একই ব্যক্তির প্রতিটি ফাউন্ডেশনে আলাদা ভূমিকা ও অনুমতি থাকতে পারবে।
- লক্ষ্য প্ল্যাটফর্ম: Android, iOS এবং Website।
- প্রাথমিকভাবে mobile-first, responsive UI; বাংলা লেখা পরিষ্কার ও সঠিক হতে হবে।
- সব foundation-এর তথ্য আলাদা রাখতে হবে। প্রতিটি ডেটা রেকর্ডে `foundation_id` থাকতে হবে এবং access control backend/security rules-এ enforce করতে হবে।

## ২. লগইন ও ফাউন্ডেশন নির্বাচন
- Google ও Email দিয়ে account login/signup।
- Login-এর পর ব্যবহারকারীর যুক্ত ফাউন্ডেশনগুলোর নাম, logo, role ও সংক্ষিপ্ত তথ্য দেখাতে হবে।
- ব্যবহারকারী একটি ফাউন্ডেশন নির্বাচন করে তার dashboard-এ প্রবেশ করবে।
- নতুন ফাউন্ডেশন তৈরি বা ID/QR দিয়ে ফাউন্ডেশনে যোগ দেওয়ার প্রবাহ থাকতে হবে।
- এক ফাউন্ডেশনের তথ্য অন্য ফাউন্ডেশনের সদস্য দেখতে পারবে না, যদি স্পষ্ট অনুমতি না থাকে।

## ৩. Foundation ID, প্রোফাইল ও QR
- ID format: তিনটি ইংরেজি অক্ষর, hyphen, ছয়টি সংখ্যা; উদাহরণ `FND-204851`।
- ID unique হতে হবে; President সেট করবেন।
- Foundation profile: logo, name, ID, description, address, founding date, member count।
- QR scan করলে সংশ্লিষ্ট ফাউন্ডেশনের public details/join application page খুলবে।
- নাম, logo, address, description ও ID পরিবর্তনের অধিকার President-এর।
- ফাউন্ডেশন স্থায়ীভাবে delete না করে suspend করার ব্যবস্থা অগ্রাধিকার পাবে; পুরোনো হিসাব ও history সংরক্ষিত থাকবে।

## ৪. সদস্য যোগদান ও আবেদন
- Join application-এ থাকবে: পূর্ণ নাম, মোবাইল, email, ঠিকানা, Facebook Link (ঐচ্ছিক), Messenger Link (ঐচ্ছিক), ঐচ্ছিক ছবি, রেফারকারী ব্যক্তির নাম এবং সংক্ষিপ্ত পরিচিতি।
- Facebook Link placeholder: `Facebook Profile Link`।
- Messenger Link placeholder: `Messenger Link`।
- Facebook/Messenger ফিল্ডের আগে আলাদা section title থাকবে না; দুটি ফিল্ডই optional।
- President সদস্যের তথ্য এবং এই দুই link edit করতে পারবেন।
- President বা দায়িত্বপ্রাপ্ত অনুমোদিত ব্যক্তি application approve/reject করবেন; আবেদনকারী notification পাবেন।
- একই ব্যক্তির duplicate membership আটকাতে হবে।
- President চাইলে নতুন membership application সাময়িকভাবে বন্ধ রাখতে পারবেন।
- সদস্যের profile পরিবর্তনের request অনুমোদিত ব্যক্তি যাচাই করবেন।

## ৫. সদস্যপদ সক্রিয়করণ ও সীমিত প্রবেশ
- সদস্যপদ সম্পূর্ণ সক্রিয় হওয়ার জন্য মোট contribution কমপক্ষে ৳১০০ হতে হবে; একাধিক কিস্তিতে দেওয়া যাবে।
- ৳১০০ পূর্ণ না হলে ব্যবহারকারী public foundation details এবং নিজের deposit history দেখতে পারবেন, কিন্তু সব member-only সুবিধা পাবেন না।
- দেখানোর নির্দিষ্ট বার্তা:
  “আপনার সদস্যপদ সম্পূর্ণ সক্রিয় করতে কমপক্ষে ১০০ টাকা জমা দিতে হবে। ১০০ টাকা পূর্ণ না হওয়া পর্যন্ত আপনি অ্যাপের সকল সদস্য-সুবিধা ব্যবহার করতে পারবেন না। তবে ফাউন্ডেশনের সাধারণ তথ্য ও আপনার নিজের জমার হিসাব দেখতে পারবেন।”

## ৬. ভূমিকা ও অনুমতি
সম্ভাব্য ভূমিকা:
- President
- Vice-President (একাধিক)
- General Secretary (একাধিক)
- Cashier/Treasurer
- Assistant Treasurer
- Project Lead
- Member
- President কর্তৃক নির্ধারিত Admin/দায়িত্বপ্রাপ্ত ব্যক্তি

নীতি:
- একজন ব্যক্তি একাধিক দায়িত্ব পেতে পারেন।
- President admin appointment, granular permission, membership approval, member management, project, notice, settings ও cash management নিয়ন্ত্রণ করবেন।
- Admin কেবল নির্দিষ্ট scope-এ কাজ করতে পারবেন; নিজে নিজের permission বাড়াতে বা অন্য admin নিয়োগ করতে পারবেন না।
- Cashier পরিবর্তন, project create/edit/close, গুরুত্বপূর্ণ settings, member remove, suspend/reactivate — কেবল President করতে পারবেন।
- গুরুত্বপূর্ণ কাজের আগে OTP/security verification থাকতে হবে।
- President অনুপস্থিত/অ্যাক্সেস হারালে successor মনোনয়ন ও নিরাপদ authority transfer-এর ব্যবস্থা নির্ধারণ করতে হবে; পুরোনো President পরে সাধারণ member হবেন।

## ৭. অর্থ ও হিসাবনীতি
- অ্যাপটি কেবল accounting record রাখবে; বাস্তবে টাকা transfer, payment gateway বা bank integration নয়।
- জমা দেওয়ার মাধ্যম: Cash, bKash, Nagad, Rocket; transaction ID optional।
- জমা General Fund বা নির্দিষ্ট Project-এ assign হবে।
- Deposit entry কেবল President, Cashier বা President-নির্ধারিত অনুমোদিত ব্যক্তি করতে পারবেন। সাধারণ সদস্য নিজের থেকে official deposit entry করতে পারবেন না।
- Member নিজের জমার history ও aggregate totals দেখবেন; অন্য সদস্যের ব্যক্তিগত deposit দেখতে পাবেন না। President/Cashier সব deposit দেখবেন।
- তালিকায় newest first।
- ভুল deposit: entry creator প্রথম এক ঘণ্টার মধ্যে edit করতে পারবেন; পরে কেবল President/Cashier। Audit history মুছে ফেলা যাবে না।
- Expense entry President/Cashier করবেন; edit/delete-ও ওই অনুমোদিত ভূমিকায় সীমাবদ্ধ এবং audit history রাখতে হবে।
- Expense entry-তে Project অথবা Others বাছাই করা যাবে। Others হলে free-text expense name দিতে হবে; তালিকায় সেই নাম দেখাতে হবে এবং তা foundation total-এ গণনা হবে, কোনো project-এর খরচে নয়।
- Expense list-এ নাম বামে, amount ডানে, newest first; list row-তে date/details দেখানোর প্রয়োজন নেই। Row খুললে name, amount, date, description, images, entry person ও edit history দেখাবে। একাধিক ছবি সংযুক্ত করা যাবে।
- Expense list-এ date filter থাকবে না।
- General Fund থেকে Project-এ অর্থ স্থানান্তর কেবল President করবেন। Internal transfer-কে আয় বা ব্যয় হিসেবে গণনা করা যাবে না; date, amount ও President-এর তথ্য log হবে।
- Reports: monthly, annual, project, general fund ও date range; PDF export।
- UI-তে “বাস্তবে জমা হয়েছে” বা “রেকর্ড করা হয়েছে” ধরনের বিভ্রান্তিকর বাক্য ব্যবহার করা যাবে না; সাধারণ “জমা/খরচ/ব্যালেন্স” হিসাবের ভাষা ব্যবহার করতে হবে।

## ৮. প্রকল্প
- উদাহরণ: শিক্ষা, চিকিৎসা সহায়তা, খাদ্য, বন্যা ত্রাণ, শীতবস্ত্র।
- প্রতিটি project-এ name, description, target, income, expense, balance, lead, progress, photos ও reports থাকবে।
- Project create/edit/close কেবল President করবেন।
- Cashier প্রকল্পের হিসাব entry করতে পারবেন, কিন্তু project create করতে পারবেন না।
- Closed project-এর records/history সংরক্ষিত থাকবে।
- সাধারণ সদস্য project progress ও aggregate figures দেখবেন; ব্যক্তিগত donation অন্যদের দেখবেন না।

## ৯. যোগাযোগ, নোটিশ, মিটিং ও ভোট
- Group chat ঐচ্ছিক এবং President-controlled toggle হবে; group President তৈরি করবেন।
- Private one-to-one chat এখনকার scope-এ থাকবে না।
- Group chat-এ photo/document share; President নির্ধারিত মেয়াদে message/media auto-delete।
- Online/last seen ব্যবহারকারী নিয়ন্ত্রণ করতে পারবেন।
- Inappropriate message report President/admin-কে করা যাবে।
- Notice President বা designated person পাঠাতে পারবেন: সবাইকে, নির্বাচিত সদস্যদের বা নির্দিষ্ট role-এ।
- Notice category: membership, deposit, expense, meeting, announcement, project, vote, other।
- পুরোনো notice থাকবে; কে পাঠিয়েছেন তা দেখাবে।
- Meeting schedule ও notification।
- Voting: topic/question/options/deadline, optional secret ballot, deadline-এ auto-close; President আগেই close করতে পারবেন; publish-এর পর ফলাফল দেখা যাবে; final decision President ঘোষণা করবেন।

## ১০. নিরাপত্তা ও অডিট
- UI লুকিয়ে রাখা যথেষ্ট নয়; server/database security rules দিয়ে প্রতিটি read/write অনুমতি যাচাই করতে হবে।
- সব query ও record foundation scope দিয়ে সীমাবদ্ধ করতে হবে।
- Role change, deposit/expense edit, fund transfer, member removal, project close এবং গুরুত্বপূর্ণ settings-এর audit log রাখতে হবে।
- Secrets/API keys কখনো public GitHub repository-তে commit করা যাবে না।
- Security Rules বাস্তব backend-এ test না করা পর্যন্ত নিরাপত্তা সম্পন্ন বলে দাবি করা যাবে না।

## ১১. ডিজাইন ও অভিজ্ঞতা
- Green/white, pale green background, subtle gray, dark green primary actions।
- Premium, minimal, mobile-first interface।
- বাংলা labels ও বানান যাচাই করতে হবে।
- কেবল প্রয়োজনীয় feature দেখাতে হবে; অপ্রয়োজনীয় dashboard cards/options যোগ করা যাবে না।
- Responsive layout এবং real-device testing দরকার।
