import { initializeApp } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-app.js";
import { getAuth, onAuthStateChanged, createUserWithEmailAndPassword, signInWithEmailAndPassword, signInWithPopup, GoogleAuthProvider, sendPasswordResetEmail, signOut } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-auth.js";
import { getFirestore, doc, getDoc, setDoc, addDoc, updateDoc, collection, collectionGroup, query, where, getDocs, runTransaction, serverTimestamp, increment, writeBatch, arrayUnion } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js";

const app = initializeApp({
  apiKey: "AIzaSyD5HN7zwnctqPnB5U-J4Py0Vj5tKReNgt0",
  authDomain: "foundation-project-bbb98.firebaseapp.com",
  projectId: "foundation-project-bbb98",
  storageBucket: "foundation-project-bbb98.firebasestorage.app",
  messagingSenderId: "328672393584",
  appId: "1:328672393584:web:f1d852e42111a898b0f7b5"
});

export const auth = getAuth(app);
export const db = getFirestore(app);
export const NEED = 100;
export const S = { lang: localStorage.getItem("lang") || "bn", user: null, profile: null };

const D = {
  bn: {
    appName: "ফাউন্ডেশন ম্যানেজমেন্ট", login: "লগইন", signup: "সাইন আপ", logout: "লগআউট", email: "ইমেইল", password: "পাসওয়ার্ড",
    name: "পূর্ণ নাম", phone: "মোবাইল নম্বর", address: "ঠিকানা", google: "Google দিয়ে লগইন", forgot: "পাসওয়ার্ড ভুলে গেছেন?",
    resetSent: "পাসওয়ার্ড রিসেটের নির্দেশনা আপনার ইমেইলে পাঠানো হয়েছে।", haveAcc: "আগে থেকে অ্যাকাউন্ট আছে? লগইন করুন",
    noAcc: "নতুন অ্যাকাউন্ট তৈরি করুন", needName: "পূর্ণ নাম লিখুন।", fillAll: "সব প্রয়োজনীয় তথ্য পূরণ করুন।",
    genErr: "কিছু একটা সমস্যা হয়েছে। আবার চেষ্টা করুন।", badCred: "ইমেইল বা পাসওয়ার্ড ভুল।", emailUsed: "এই ইমেইলে আগে থেকেই অ্যাকাউন্ট আছে।",
    weakPass: "পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।", badEmail: "ইমেইল ঠিকমতো লিখুন।",
    myFound: "আমার ফাউন্ডেশন", newFound: "নতুন ফাউন্ডেশন", noFound: "আপনি এখনো কোনো ফাউন্ডেশনের সদস্য নন।",
    createFound: "ফাউন্ডেশন তৈরি করুন", fName: "ফাউন্ডেশনের নাম", fDesc: "সংক্ষিপ্ত বিবরণ", fDate: "প্রতিষ্ঠার তারিখ",
    searchId: "Foundation ID দিয়ে খুঁজুন", search: "খুঁজুন", invalidId: "ভুল বা অকার্যকর Foundation ID। ফরম্যাট: ৩টি ইংরেজি অক্ষর-৬টি সংখ্যা।",
    notFound: "এই ID-তে কোনো ফাউন্ডেশন পাওয়া যায়নি।", applyForm: "সদস্য হওয়ার আবেদন", fb: "Facebook Link (ঐচ্ছিক)",
    msg: "Messenger Link (ঐচ্ছিক)", referrer: "কে রেফার করেছেন", intro: "নিজের সম্পর্কে সংক্ষিপ্ত পরিচিতি",
    appSent: "আবেদন জমা হয়েছে। অনুমোদনের অপেক্ষায় থাকুন।", dup: "আপনি ইতোমধ্যে আবেদন পাঠিয়েছেন বা সদস্য।",
    sendReq: "রিকোয়েস্ট পাঠান", back: "ফিরে যান", enter: "প্রবেশ করুন", member: "সদস্য", pending: "অপেক্ষমাণ",
    approved: "অনুমোদিত", rejected: "প্রত্যাখ্যাত", cancelled: "বাতিল", cancel: "বাতিল করুন", activation: "সদস্যপদ সক্রিয়করণ",
    activeMsg: "আপনার সদস্যপদ সক্রিয়। সব সদস্য-সুবিধা চালু আছে।",
    inactiveMsg: "আপনার সদস্যপদ সম্পূর্ণ সক্রিয় করতে কমপক্ষে ১০০ টাকা জমা দিতে হবে। ১০০ টাকা পূর্ণ না হওয়া পর্যন্ত আপনি অ্যাপের সকল সদস্য-সুবিধা ব্যবহার করতে পারবেন না। তবে ফাউন্ডেশনের সাধারণ তথ্য ও আপনার নিজের জমার হিসাব দেখতে পারবেন।",
    needed: "প্রয়োজনীয় টাকা", paid: "এ পর্যন্ত জমা", remaining: "বাকি টাকা", memberCount: "মোট সদস্য",
    pendingApps: "অপেক্ষমাণ আবেদন", totalDeposit: "মোট জমা", role: "আপনার পদ", role_president: "সভাপতি", role_cashier: "ক্যাশিয়ার",
    role_member: "সাধারণ সদস্য", members: "সদস্য", deposits: "জমা", apps: "আবেদন", settings: "সেটিংস", dash: "ড্যাশবোর্ড",
    addDeposit: "নতুন জমা এন্ট্রি", amount: "টাকার পরিমাণ", date: "তারিখ", method: "মাধ্যম", txid: "Transaction ID",
    note: "মন্তব্য", save: "সংরক্ষণ করুন", you: "আপনি", noApps: "এখন কোনো অপেক্ষমাণ আবেদন নেই।", approve: "অনুমোদন",
    reject: "প্রত্যাখ্যান", saved: "সফলভাবে সংরক্ষণ হয়েছে।", confirmCancel: "এই জমা বাতিল করবেন? রেকর্ড মুছে যাবে না, বাতিল হিসেবে থাকবে।",
    language: "ভাষা", foundationInfo: "ফাউন্ডেশনের তথ্য", foundedOn: "প্রতিষ্ঠার তারিখ", notMember: "আপনি এই ফাউন্ডেশনের সদস্য নন।",
    qr: "QR স্ক্যান এই সংস্করণে এখনো যুক্ত হয়নি।", approvedDone: "আবেদন অনুমোদিত হয়েছে।", rejectedDone: "আবেদন প্রত্যাখ্যাত হয়েছে।", expenses: "খরচ", addExpense: "নতুন খরচ এন্ট্রি", expName: "খরচের নাম", expDetail: "বিস্তারিত বিবরণ", others: "Others (সাধারণ খরচ)", category: "খাত", balance: "বর্তমান ব্যালেন্স", totalExpense: "মোট খরচ", entered: "এন্ট্রি করেছেন", panel_president: "সভাপতি প্যানেল", panel_cashier: "ক্যাশিয়ার প্যানেল", noItems: "এখনো কোনো তথ্য নেই।", project: "প্রকল্প", projects: "প্রকল্প", general: "সাধারণ তহবিল", addProject: "নতুন প্রকল্প", lead: "দায়িত্বপ্রাপ্ত ব্যক্তি", goal: "লক্ষ্য", closeProj: "প্রকল্প বন্ধ করুন", transfer: "তহবিল থেকে প্রকল্পে স্থানান্তর", toProject: "কোন প্রকল্পে", generalBal: "সাধারণ তহবিলের ব্যালেন্স", running: "চলমান", closed: "বন্ধ", collected: "সংগৃহীত", spent: "খরচ", noBalance: "সাধারণ তহবিলে পর্যাপ্ত ব্যালেন্স নেই।", reports: "রিপোর্ট", period: "সময়সীমা", fromDate: "শুরুর তারিখ", toDate: "শেষ তারিখ", generate: "রিপোর্ট দেখুন", printPdf: "PDF হিসেবে সংরক্ষণ", income: "মোট জমা", txns: "লেনদেনের তালিকা", kind: "ধরন", notices: "নোটিশ", addNotice: "নতুন নোটিশ প্রকাশ", nTitle: "শিরোনাম", nBody: "বিস্তারিত", nCat: "বিষয়", publish: "প্রকাশ করুন", publishedBy: "প্রকাশ করেছেন", noNotices: "এখনো কোনো নোটিশ প্রকাশ করা হয়নি।", cat_membership: "সদস্যপদ", cat_deposit: "জমা", cat_expense: "খরচ", cat_meeting: "মিটিং", cat_announcement: "ঘোষণা", cat_project: "প্রকল্প", cat_voting: "ভোট", cat_other: "অন্যান্য", addMeeting: "নতুন মিটিং", time: "সময়", place: "স্থান", addVote: "নতুন ভোট", question: "ভোটের বিষয়", optionsHint: "বিকল্পগুলো কমা দিয়ে লিখুন (কমপক্ষে দুটি)", deadline: "শেষ সময়", vote: "ভোট দিন", alreadyVoted: "আপনি এই ভোটে ইতোমধ্যে ভোট দিয়েছেন।", closeVote: "ভোট বন্ধ করুন", publishResults: "ফল প্রকাশ করুন", send: "পাঠান", features: "পেজ চালু / বন্ধ", feat_meetings: "মিটিং", feat_voting: "ভোট", feat_chat: "গ্রুপ চ্যাট", on: "চালু", off: "বন্ধ", meetings: "মিটিং", voting: "ভোট", chat: "চ্যাট", voteClosed: "এই ভোট এখন বন্ধ।", notifications: "নোটিফিকেশন", unread: "না-পড়া", markAllRead: "সব পড়া হয়েছে", new: "নতুন", n_notice: "নতুন নোটিশ প্রকাশিত", n_meeting: "নতুন মিটিং", n_vote: "নতুন ভোট শুরু", n_approved: "আপনার সদস্য আবেদন অনুমোদিত", n_rejected: "আপনার সদস্য আবেদন প্রত্যাখ্যাত", n_deposit: "আপনার নামে জমা এন্ট্রি হয়েছে"
  },
  en: {
    appName: "Foundation Management", login: "Login", signup: "Sign up", logout: "Logout", email: "Email", password: "Password",
    name: "Full name", phone: "Mobile number", address: "Address", google: "Continue with Google", forgot: "Forgot password?",
    resetSent: "Password reset instructions have been sent to your email.", haveAcc: "Already have an account? Log in",
    noAcc: "Create a new account", needName: "Please enter your full name.", fillAll: "Please fill in all required fields.",
    genErr: "Something went wrong. Please try again.", badCred: "Wrong email or password.", emailUsed: "An account with this email already exists.",
    weakPass: "Password must be at least 6 characters.", badEmail: "Please enter a valid email.",
    myFound: "My foundations", newFound: "New foundation", noFound: "You are not a member of any foundation yet.",
    createFound: "Create foundation", fName: "Foundation name", fDesc: "Short description", fDate: "Founding date",
    searchId: "Search by Foundation ID", search: "Search", invalidId: "Invalid Foundation ID. Format: 3 English letters-6 digits.",
    notFound: "No foundation found with this ID.", applyForm: "Membership application", fb: "Facebook link (optional)",
    msg: "Messenger link (optional)", referrer: "Referred by", intro: "Short introduction about yourself",
    appSent: "Application submitted. Please wait for approval.", dup: "You have already applied or are a member.",
    sendReq: "Send request", back: "Back", enter: "Enter", member: "Member", pending: "Pending", approved: "Approved",
    rejected: "Rejected", cancelled: "Cancelled", cancel: "Cancel entry", activation: "Membership activation",
    activeMsg: "Your membership is active. All member benefits are enabled.",
    inactiveMsg: "To fully activate your membership, you must deposit at least BDT 100. Until BDT 100 is complete you cannot use the member features of the app. You can still view general foundation information and your own deposit history.",
    needed: "Required amount", paid: "Paid so far", remaining: "Remaining", memberCount: "Total members",
    pendingApps: "Pending applications", totalDeposit: "Total deposits", role: "Your role", role_president: "President",
    role_cashier: "Cashier", role_member: "General member", members: "Members", deposits: "Deposits", apps: "Applications",
    settings: "Settings", dash: "Dashboard", addDeposit: "New deposit entry", amount: "Amount", date: "Date", method: "Method",
    txid: "Transaction ID", note: "Note", save: "Save", you: "You", noApps: "No pending applications right now.",
    approve: "Approve", reject: "Reject", saved: "Saved successfully.", confirmCancel: "Cancel this deposit? The record stays, marked as cancelled.",
    language: "Language", foundationInfo: "Foundation information", foundedOn: "Founded on", notMember: "You are not a member of this foundation.",
    qr: "QR scanning is not yet added in this version.", approvedDone: "Application approved.", rejectedDone: "Application rejected.", expenses: "Expenses", addExpense: "New expense entry", expName: "Expense name", expDetail: "Details", others: "Others (general expense)", category: "Category", balance: "Current balance", totalExpense: "Total expenses", entered: "Entered by", panel_president: "President panel", panel_cashier: "Cashier panel", noItems: "No records yet.", project: "Project", projects: "Projects", general: "General fund", addProject: "New project", lead: "Responsible person", goal: "Goal", closeProj: "Close project", transfer: "Transfer from general fund to project", toProject: "To project", generalBal: "General fund balance", running: "Running", closed: "Closed", collected: "Collected", spent: "Spent", noBalance: "Not enough balance in the general fund.", reports: "Reports", period: "Period", fromDate: "From", toDate: "To", generate: "Show report", printPdf: "Save as PDF", income: "Total deposits", txns: "Transactions", kind: "Type", notices: "Notices", addNotice: "Publish new notice", nTitle: "Title", nBody: "Details", nCat: "Category", publish: "Publish", publishedBy: "Published by", noNotices: "No notices published yet.", cat_membership: "Membership", cat_deposit: "Deposit", cat_expense: "Expense", cat_meeting: "Meeting", cat_announcement: "Announcement", cat_project: "Project", cat_voting: "Voting", cat_other: "Other", addMeeting: "New meeting", time: "Time", place: "Place", addVote: "New vote", question: "Question", optionsHint: "Options, comma separated (at least two)", deadline: "Deadline", vote: "Vote", alreadyVoted: "You have already voted in this poll.", closeVote: "Close vote", publishResults: "Publish results", send: "Send", features: "Show / hide sections", feat_meetings: "Meetings", feat_voting: "Voting", feat_chat: "Group chat", on: "On", off: "Off", meetings: "Meetings", voting: "Voting", chat: "Chat", voteClosed: "This vote is closed.", notifications: "Notifications", unread: "Unread", markAllRead: "Mark all as read", new: "New", n_notice: "New notice published", n_meeting: "New meeting", n_vote: "New vote opened", n_approved: "Your membership application was approved", n_rejected: "Your membership application was rejected", n_deposit: "A deposit was recorded for you"
  }
};

export const t = k => D[S.lang][k] ?? D.bn[k] ?? k;
export const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
export const money = n => S.lang === "bn" ? "৳ " + Number(n).toLocaleString("bn-BD") : "BDT " + Number(n).toLocaleString("en-US");
export const fmt = d => { if (!d) return ""; const x = d.toDate ? d.toDate() : new Date(d); return x.toLocaleDateString(S.lang === "bn" ? "bn-BD" : "en-GB"); };
export const setLang = l => { localStorage.setItem("lang", l); location.reload(); };
export const ERR = { "auth/invalid-credential": "badCred", "auth/wrong-password": "badCred", "auth/user-not-found": "badCred", "auth/email-already-in-use": "emailUsed", "auth/weak-password": "weakPass", "auth/invalid-email": "badEmail" };

// ---------- Auth ----------
export const watchAuth = cb => onAuthStateChanged(auth, async u => {
  S.user = u;
  if (u) { const p = await getDoc(doc(db, "users", u.uid)); S.profile = p.exists() ? p.data() : { name: u.displayName || "", email: u.email || "" }; }
  cb(u);
});
export const login = (e, p) => signInWithEmailAndPassword(auth, e, p);
export const signup = async (name, e, p) => {
  const c = await createUserWithEmailAndPassword(auth, e, p);
  await setDoc(doc(db, "users", c.user.uid), { name, email: e, createdAt: serverTimestamp() });
};
export const googleLogin = async () => {
  const c = await signInWithPopup(auth, new GoogleAuthProvider());
  const r = doc(db, "users", c.user.uid);
  if (!(await getDoc(r)).exists()) await setDoc(r, { name: c.user.displayName || "", email: c.user.email || "", createdAt: serverTimestamp() });
};
export const resetPw = e => sendPasswordResetEmail(auth, e);
export const logout = () => signOut(auth);

// ---------- Audit ----------
export const audit = (fid, action, target = "") =>
  addDoc(collection(db, "foundations", fid, "audit"), { action, target, by: S.user.uid, at: serverTimestamp() }).catch(() => {});

// ---------- Foundation & membership ----------
const genCode = () => {
  const L = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
  let s = ""; for (let i = 0; i < 3; i++) s += L[Math.floor(Math.random() * 26)];
  return s + "-" + String(100000 + Math.floor(Math.random() * 900000));
};
export const getFoundation = async fid => { const s = await getDoc(doc(db, "foundations", fid)); return s.exists() ? s.data() : null; };
export const memberOf = async (fid, uid = S.user.uid) => { const s = await getDoc(doc(db, "foundations", fid, "members", uid)); return s.exists() ? s.data() : null; };
export const appOf = async fid => { const s = await getDoc(doc(db, "foundations", fid, "applications", S.user.uid)); return s.exists() ? s.data().status : "none"; };

export async function myFoundations() {
  const [ms, as] = await Promise.all([
    getDocs(query(collectionGroup(db, "members"), where("uid", "==", S.user.uid))),
    getDocs(query(collectionGroup(db, "applications"), where("uid", "==", S.user.uid)))
  ]);
  const map = {};
  as.forEach(d => { const fid = d.ref.parent.parent.id; map[fid] = { fid, st: d.data().status }; });
  ms.forEach(d => { const fid = d.ref.parent.parent.id; map[fid] = { fid, st: "member", role: d.data().role }; });
  return Promise.all(Object.values(map).map(async m => ({ ...m, name: (await getFoundation(m.fid))?.name || m.fid })));
}

export async function createFoundation(f) {
  let id = "";
  for (let i = 0; i < 10 && !id; i++) {
    const code = genCode();
    const ok = await runTransaction(db, async tx => {
      const r = doc(db, "foundations", code);
      if ((await tx.get(r)).exists()) return false;
      tx.set(r, { ...f, foundationId: code, presidentUid: S.user.uid, status: "active", memberCount: 1, totalDeposit: 0, totalExpense: 0, createdAt: serverTimestamp() });
      return true;
    });
    if (ok) id = code;
  }
  if (!id) throw new Error("id");
  await setDoc(doc(db, "foundations", id, "members", S.user.uid), {
    uid: S.user.uid, name: S.profile?.name || "", email: S.user.email || "", phone: S.profile?.phone || "", role: "president", joinedAt: serverTimestamp()
  });
  await audit(id, "foundation_created");
  return id;
}

export async function applyTo(fid, form) {
  const ref = doc(db, "foundations", fid, "applications", S.user.uid);
  const ex = await getDoc(ref);
  if (ex.exists() && ex.data().status !== "rejected") throw new Error("dup");
  await setDoc(ref, { ...form, uid: S.user.uid, status: "pending", createdAt: serverTimestamp() });
}

export async function decide(fid, uid, status) {
  const ref = doc(db, "foundations", fid, "applications", uid);
  const a = (await getDoc(ref)).data();
  await updateDoc(ref, { status, decidedBy: S.user.uid, decidedAt: serverTimestamp() });
  if (status === "approved") {
    await setDoc(doc(db, "foundations", fid, "members", uid), {
      uid, name: a.name, phone: a.phone, email: a.email, address: a.address, fb: a.fb || "", msg: a.msg || "", role: "member", joinedAt: serverTimestamp()
    });
    await updateDoc(doc(db, "foundations", fid), { memberCount: increment(1) });
  }
  await audit(fid, "application_" + status, uid);
  await notify(fid, uid, status === "approved" ? "n_approved" : "n_rejected", fid);
}

export const pendingApps = async fid => (await getDocs(query(collection(db, "foundations", fid, "applications"), where("status", "==", "pending")))).docs.map(d => ({ id: d.id, ...d.data() }));
export const listMembers = async fid => (await getDocs(collection(db, "foundations", fid, "members"))).docs.map(d => ({ id: d.id, ...d.data() }));
export const setRole = async (fid, uid, role) => { await updateDoc(doc(db, "foundations", fid, "members", uid), { role }); await audit(fid, "role_changed", uid + ":" + role); };

// ---------- Deposits ----------
export const listDeposits = async (fid, onlyUid) => {
  const c = collection(db, "foundations", fid, "deposits");
  const s = await getDocs(onlyUid ? query(c, where("uid", "==", onlyUid)) : c);
  return s.docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => String(b.date).localeCompare(String(a.date)));
};
export const addDeposit = async (fid, d) => {
  const ref = doc(collection(db, "foundations", fid, "deposits"));
  const b = writeBatch(db);
  b.set(ref, { ...d, cancelled: false, byUid: S.user.uid, createdAt: serverTimestamp() });
  b.update(doc(db, "foundations", fid), { totalDeposit: increment(Number(d.amount)) });
  await b.commit();
  await audit(fid, "deposit_added", ref.id);
  await notify(fid, d.uid, "n_deposit", String(d.amount));
};
export const cancelDeposit = async (fid, id, amount) => {
  const b = writeBatch(db);
  b.update(doc(db, "foundations", fid, "deposits", id), { cancelled: true, cancelledBy: S.user.uid, cancelledAt: serverTimestamp() });
  b.update(doc(db, "foundations", fid), { totalDeposit: increment(-Number(amount)) });
  await b.commit();
  await audit(fid, "deposit_cancelled", id);
};
export const paidOf = (deps, uid) => deps.filter(d => d.uid === uid && !d.cancelled).reduce((a, d) => a + Number(d.amount || 0), 0);

export const listExpenses = async fid => (await getDocs(collection(db, "foundations", fid, "expenses")))
  .docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => String(b.date).localeCompare(String(a.date)));
export const addExpense = async (fid, e) => {
  const ref = doc(collection(db, "foundations", fid, "expenses"));
  const b = writeBatch(db);
  b.set(ref, { ...e, cancelled: false, byUid: S.user.uid, createdAt: serverTimestamp() });
  b.update(doc(db, "foundations", fid), { totalExpense: increment(Number(e.amount)) });
  await b.commit();
  await audit(fid, "expense_added", ref.id);
};
export const cancelExpense = async (fid, id, amount) => {
  const b = writeBatch(db);
  b.update(doc(db, "foundations", fid, "expenses", id), { cancelled: true, cancelledBy: S.user.uid, cancelledAt: serverTimestamp() });
  b.update(doc(db, "foundations", fid), { totalExpense: increment(-Number(amount)) });
  await b.commit();
  await audit(fid, "expense_cancelled", id);
};

export const listNotices = async fid => (await getDocs(collection(db, "foundations", fid, "notices")))
  .docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => String(b.date).localeCompare(String(a.date)));
export const addNotice = async (fid, n) => {
  const r = await addDoc(collection(db, "foundations", fid, "notices"), { ...n, byUid: S.user.uid, byName: S.profile?.name || "", createdAt: serverTimestamp() });
  await audit(fid, "notice_published", r.id);
  await notify(fid, "all", "n_notice", n.title);
};

export const listProjects = async fid => (await getDocs(collection(db, "foundations", fid, "projects"))).docs.map(d => ({ id: d.id, ...d.data() }));
export const addProject = async (fid, p) => {
  const r = await addDoc(collection(db, "foundations", fid, "projects"), { ...p, status: "running", createdBy: S.user.uid, createdAt: serverTimestamp() });
  await audit(fid, "project_created", r.id);
};
export const setProjectStatus = async (fid, id, status) => {
  await updateDoc(doc(db, "foundations", fid, "projects", id), { status });
  await audit(fid, "project_" + status, id);
};
export const listTransfers = async fid => (await getDocs(collection(db, "foundations", fid, "transfers"))).docs.map(d => ({ id: d.id, ...d.data() }));
export const addTransfer = async (fid, tr) => {
  await addDoc(collection(db, "foundations", fid, "transfers"), { ...tr, byUid: S.user.uid, createdAt: serverTimestamp() });
  await audit(fid, "transfer_added", tr.projectId);
};
export const projectStats = (pid, deps, exp, trs) => {
  const inc = deps.filter(x => x.projectId === pid && !x.cancelled).reduce((a, x) => a + Number(x.amount || 0), 0)
    + trs.filter(x => x.projectId === pid).reduce((a, x) => a + Number(x.amount || 0), 0);
  const out = exp.filter(x => x.projectId === pid && !x.cancelled).reduce((a, x) => a + Number(x.amount || 0), 0);
  return { inc, out, rem: inc - out };
};
export const generalBalance = (deps, exp, trs) => {
  const inn = deps.filter(x => !x.projectId && !x.cancelled).reduce((a, x) => a + Number(x.amount || 0), 0);
  const out = exp.filter(x => !x.projectId && !x.cancelled).reduce((a, x) => a + Number(x.amount || 0), 0);
  const moved = trs.reduce((a, x) => a + Number(x.amount || 0), 0);
  return inn - out - moved;
};

// ---------- Feature switches (president controls), meetings, group chat, voting ----------
const ICON = {
  deposits: '<path d="M4 7h16v10H4z"/><path d="M8 12h8"/>',
  expenses: '<path d="M12 19V5"/><path d="M6 11l6-6 6 6"/>',
  projects: '<path d="M3 7h18v12H3z"/><path d="M8 7V5h8v2"/>',
  reports: '<path d="M5 20V10M12 20V4M19 20v-7"/>',
  notices: '<path d="M4 10v4h4l7 4V6L8 10z"/>',
  meetings: '<rect x="4" y="5" width="16" height="15" rx="2"/><path d="M4 10h16M9 3v4M15 3v4"/>',
  voting: '<rect x="4" y="8" width="16" height="12" rx="2"/><path d="M9 8V5h6v3"/>',
  chat: '<path d="M4 5h16v11H9l-5 4z"/>',
  members: '<circle cx="9" cy="8" r="3"/><circle cx="16" cy="9" r="2.5"/><path d="M3 19c0-3 3-5 6-5s6 2 6 5M14 19c0-2 2-3.5 4-3.5s3 1 3 3"/>',
  apps: '<path d="M5 4h14v16H5z"/><path d="M9 12l2 2 4-4"/>'
};
export const heroCard = (F, FID, roleLabel, balance) => `<div class="hero">
  <div class="hero-top"><div class="hero-mark">${esc((F?.name || "?")[0])}</div>
  <div><div class="hero-name">${esc(F?.name || "")}</div><div class="hero-sub">ID ${esc(FID)} · ${esc(roleLabel)}</div></div></div>
  <div class="hero-bal"><span>${t("balance")}</span><b>${money(balance)}</b></div></div>`;
export const quickGrid = keys => `<div class="qgrid">${keys.filter(k => ICON[k]).map(k =>
  `<button class="qtile" data-act="tab" data-tab="${k}"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICON[k]}</svg><span>${t(k)}</span></button>`).join("")}</div>`;

// ---------- Notifications ----------
export const notify = (fid, to, kind, body = "") =>
  addDoc(collection(db, "foundations", fid, "notifications"), { to, kind, body, readBy: [], createdAt: serverTimestamp() }).catch(() => {});
export const listNotifs = async (fid, uid) => {
  const s = await getDocs(query(collection(db, "foundations", fid, "notifications"), where("to", "in", [uid, "all"])));
  return s.docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => (b.createdAt?.seconds || 0) - (a.createdAt?.seconds || 0)).slice(0, 100);
};
export const unreadCount = (list, uid) => list.filter(n => !(n.readBy || []).includes(uid)).length;
export const readAllNotifs = async (fid, uid) => {
  const list = await listNotifs(fid, uid), b = writeBatch(db);
  list.filter(n => !(n.readBy || []).includes(uid)).forEach(n => b.update(doc(db, "foundations", fid, "notifications", n.id), { readBy: arrayUnion(uid) }));
  await b.commit();
};
export async function viewNotifications(c) {
  const list = await listNotifs(c.FID, c.uid);
  const unread = unreadCount(list, c.uid);
  const head = unread ? `<div class="row between" style="margin-bottom:12px"><span class="muted">${t("unread")}: ${unread}</span><button class="btn ghost sm" data-act="readAll">${t("markAllRead")}</button></div>` : "";
  const rows = list.map(n => { const isNew = !(n.readBy || []).includes(c.uid);
    return `<div class="item" style="${isNew ? "" : "opacity:.6"}"><div class="row between"><b>${t(n.kind)}</b>${isNew ? `<span class="badge">${t("new")}</span>` : ""}</div>
      <div class="muted">${esc(n.body || "")}</div></div>`; }).join("");
  return head + `<div class="card">${rows || t("noItems")}</div>`;
}

export const errKey = err => ERR[err.code] || ({ dup: "alreadyVoted", closed: "voteClosed", fill: "fillAll" }[err.message]) || "genErr";
export const featureOn = (F, k) => (F?.features?.[k] ?? true);
export const setFeature = async (fid, k, on) => { await updateDoc(doc(db, "foundations", fid), { [`features.${k}`]: on }); await audit(fid, "feature_" + k, on ? "on" : "off"); };

export const listMeetings = async fid => (await getDocs(collection(db, "foundations", fid, "meetings"))).docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => String(a.date).localeCompare(String(b.date)));
export const addMeeting = async (fid, m) => { const r = await addDoc(collection(db, "foundations", fid, "meetings"), { ...m, byName: S.profile?.name || "", createdAt: serverTimestamp() }); await audit(fid, "meeting_created", r.id); await notify(fid, "all", "n_meeting", m.title); };

export const listChat = async fid => (await getDocs(collection(db, "foundations", fid, "chat"))).docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => (a.createdAt?.seconds || 0) - (b.createdAt?.seconds || 0)).slice(-100);
export const sendChat = (fid, text) => addDoc(collection(db, "foundations", fid, "chat"), { text, byUid: S.user.uid, byName: S.profile?.name || "", createdAt: serverTimestamp() });

export const listVotes = async fid => (await getDocs(collection(db, "foundations", fid, "votes"))).docs.map(d => ({ id: d.id, ...d.data() })).sort((a, b) => String(b.deadline).localeCompare(String(a.deadline)));
export const addVote = async (fid, v) => {
  const r = await addDoc(collection(db, "foundations", fid, "votes"), { question: v.question, options: v.options, deadline: v.deadline, status: "open", resultsPublished: false, tally: v.options.map(() => 0), byName: S.profile?.name || "", createdAt: serverTimestamp() });
  await audit(fid, "vote_created", r.id);
  await notify(fid, "all", "n_vote", v.question);
};
export const myVoted = async (fid, vid) => (await getDoc(doc(db, "foundations", fid, "votes", vid, "responses", S.user.uid))).exists();
export const castVote = async (fid, vid, idx) => {
  const vref = doc(db, "foundations", fid, "votes", vid), rref = doc(db, "foundations", fid, "votes", vid, "responses", S.user.uid);
  await runTransaction(db, async tx => {
    const v = await tx.get(vref);
    if (!v.exists() || v.data().status !== "open" || v.data().deadline < new Date().toISOString().slice(0, 10)) throw new Error("closed");
    if ((await tx.get(rref)).exists()) throw new Error("dup");
    const tally = [...v.data().tally]; tally[idx] += 1;
    tx.update(vref, { tally });
    tx.set(rref, { at: serverTimestamp() });
  });
};
export const setVoteState = async (fid, vid, data) => { await updateDoc(doc(db, "foundations", fid, "votes", vid), data); await audit(fid, "vote_" + Object.keys(data)[0], vid); };

export async function viewMeetings(c) {
  const list = await listMeetings(c.FID);
  const form = c.isPres ? `<div class="card noprint"><h3>${t("addMeeting")}</h3>
    <label>${t("nTitle")}</label><input id="mTitle">
    <div class="grid2"><div><label>${t("date")}</label><input id="mDate" type="date"></div><div><label>${t("time")}</label><input id="mTime" type="time"></div></div>
    <label>${t("place")}</label><input id="mPlace"><label>${t("nBody")}</label><textarea id="mBody" rows="2"></textarea>
    <button class="btn" data-act="addMeeting">${t("publish")}</button></div>` : "";
  const items = list.map(m => `<div class="item"><b>${esc(m.title)}</b><div class="muted">${fmt(m.date)} · ${esc(m.time || "—")} · ${esc(m.place || "—")}</div><p>${esc(m.body || "")}</p></div>`).join("");
  return form + `<div class="card">${items || t("noItems")}</div>`;
}

export async function viewVoting(c) {
  const list = await listVotes(c.FID);
  const today = new Date().toISOString().slice(0, 10);
  const form = c.isPres ? `<div class="card noprint"><h3>${t("addVote")}</h3>
    <label>${t("question")}</label><input id="vQ">
    <label>${t("optionsHint")}</label><input id="vOpts">
    <label>${t("deadline")}</label><input id="vDead" type="date">
    <button class="btn" data-act="addVote">${t("publish")}</button></div>` : "";
  const cards = [];
  for (const x of list) {
    const voted = await myVoted(c.FID, x.id);
    const open = x.status === "open" && x.deadline >= today;
    const show = c.isPres || x.resultsPublished;
    const total = x.tally.reduce((a, b) => a + b, 0) || 1;
    cards.push(`<div class="card"><div class="row between"><b>${esc(x.question)}</b><span class="badge ${open ? "" : "bad"}">${t(open ? "running" : "closed")}</span></div>
      <div class="muted">${t("deadline")}: ${fmt(x.deadline)}</div>
      ${x.options.map((o, i) => `<div class="item"><div class="row between"><span>${esc(o)}</span>
        ${open && !voted ? `<button class="btn sm" data-act="castVote" data-v="${x.id}" data-i="${i}">${t("vote")}</button>` : show ? `<b>${x.tally[i]}</b>` : ""}</div>
        ${show ? `<div class="bar" style="margin-top:6px"><div style="width:${x.tally[i] / total * 100}%"></div></div>` : ""}</div>`).join("")}
      <div class="muted" style="margin-top:8px">${voted ? t("alreadyVoted") : ""}</div>
      ${c.isPres && x.status === "open" ? `<button class="btn ghost sm" data-act="closeVote" data-v="${x.id}">${t("closeVote")}</button> ` : ""}
      ${c.isPres && !x.resultsPublished ? `<button class="btn ghost sm" data-act="pubVote" data-v="${x.id}">${t("publishResults")}</button>` : ""}</div>`);
  }
  return form + (cards.join("") || `<div class="card muted">${t("noItems")}</div>`);
}

export async function viewChat(c) {
  const msgs = await listChat(c.FID);
  const log = msgs.map(m => `<div class="item" style="${m.byUid === c.uid ? "text-align:right" : ""}"><b>${esc(m.byName || "—")}</b>
    <div>${esc(m.text)}</div></div>`).join("");
  return `<div class="card"><div style="max-height:60vh;overflow:auto">${log || t("noItems")}</div>
    <div class="row" style="margin-top:12px"><input id="cText" maxlength="500" style="flex:1"><button class="btn" data-act="sendChat">${t("send")}</button></div></div>`;
}

export async function featureAct(act, el, c) {
  const FID = c.FID;
  if (act === "addMeeting") { const title = c.v("mTitle"); if (!title) throw new Error("fill");
    await addMeeting(FID, { title, date: c.v("mDate"), time: c.v("mTime"), place: c.v("mPlace"), body: c.v("mBody") }); return true; }
  if (act === "addVote") { const question = c.v("vQ"), options = c.v("vOpts").split(",").map(s => s.trim()).filter(Boolean), deadline = c.v("vDead");
    if (!question || options.length < 2 || !deadline) throw new Error("fill");
    await addVote(FID, { question, options, deadline }); return true; }
  if (act === "castVote") { await castVote(FID, el.dataset.v, Number(el.dataset.i)); return true; }
  if (act === "closeVote") { await setVoteState(FID, el.dataset.v, { status: "closed" }); return true; }
  if (act === "pubVote") { await setVoteState(FID, el.dataset.v, { resultsPublished: true }); return true; }
  if (act === "sendChat") { const text = c.v("cText"); if (!text) throw new Error("fill"); await sendChat(FID, text); return true; }
  if (act === "readAll") { await readAllNotifs(FID, c.uid); return true; }
  if (act === "feat") { await setFeature(FID, el.dataset.k, el.dataset.on === "1"); return true; }
  return false;
}
