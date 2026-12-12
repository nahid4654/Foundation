// connector.js: the one shared module for every page (index.html, main.html, later officer/member/vote).
// Fill firebaseConfig from Firebase Console > Project settings > Your apps > Web app.
import { initializeApp } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-app.js";
import {
  getAuth, onAuthStateChanged, signInWithEmailAndPassword, createUserWithEmailAndPassword,
  signInWithPopup, GoogleAuthProvider, sendPasswordResetEmail, signOut as fbSignOut,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-auth.js";
import {
  getFirestore, doc, getDoc, setDoc, updateDoc, collection, getDocs, query, where,
  onSnapshot, orderBy, runTransaction, serverTimestamp, writeBatch,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js";

export const firebaseConfig = {
  apiKey: "AIzaSyD5HN7zwnctqPnB5U-J4Py0Vj5tKReNgt0",
  authDomain: "foundation-project-bbb98.firebaseapp.com",
  projectId: "foundation-project-bbb98",
  storageBucket: "foundation-project-bbb98.firebasestorage.app",
  messagingSenderId: "328672393584",
  appId: "1:328672393584:web:f1d852e42111a898b0f7b5",
  measurementId: "G-Q7CMJXG954",
};

export const configured = !Object.values(firebaseConfig).some((v) => String(v).startsWith("PASTE"));
const app = initializeApp(firebaseConfig);
export const auth = getAuth(app);
export const db = getFirestore(app);

// ---------- Labels, roles, permissions ----------
export const ROLE_LABELS = {
  president: "সভাপতি", vice_president: "সহ-সভাপতি", general_secretary: "সাধারণ সম্পাদক",
  cashier: "ক্যাশিয়ার", assistant_treasurer: "সহকারী ক্যাশিয়ার", project_lead: "প্রজেক্ট দায়িত্বপ্রাপ্ত",
  admin: "অ্যাডমিন", member: "সাধারণ সদস্য",
};

export const PERMISSION_LABELS = {
  "members.view": "সদস্য দেখা", "members.edit": "সদস্যের তথ্য সম্পাদনা",
  "members.suspend": "সদস্য স্থগিত / সক্রিয় করা", "applications.review": "সদস্য আবেদন অনুমোদন / প্রত্যাখ্যান",
  "deposits.create": "জমা এন্ট্রি", "deposits.edit": "জমা সংশোধন", "expenses.create": "খরচ এন্ট্রি",
  "reports.view": "রিপোর্ট দেখা", "projects.view": "প্রকল্পের তথ্য দেখা", "notices.publish": "নোটিশ প্রকাশ",
  "meetings.manage": "মিটিং তৈরি / সম্পাদনা", "votes.manage": "ভোট তৈরি",
  "admins.manage": "অ্যাডমিন নিয়োগ (শুধু সভাপতি)", "settings.manage": "ফাউন্ডেশন সেটিংস (শুধু সভাপতি)",
};
export const PRESIDENT_ONLY = ["admins.manage", "settings.manage"];
export const ROLE_DEFAULTS = {
  vice_president: ["members.view"],
  general_secretary: ["members.view", "notices.publish", "meetings.manage"],
  cashier: ["members.view", "deposits.create", "deposits.edit", "expenses.create", "reports.view"],
  assistant_treasurer: ["deposits.create"],
  project_lead: ["projects.view"],
  admin: [], member: [],
};
export const ASSIGNABLE_ROLES = ["vice_president", "general_secretary", "cashier", "assistant_treasurer", "project_lead", "admin", "member"];
export const STATUS_LABELS = {
  active: "সক্রিয়", inactive: "সক্রিয় নয় (১০০ টাকা বাকি)", suspended: "স্থগিত", removed: "অপসারিত",
};
export const ACTIVATION_AMOUNT = 100;
export const ID_PATTERN = /^[A-Z]{3}-[0-9]{6}$/;

export function buildPermissions(role, toggles = {}) {
  const all = {};
  if (role === "president") {
    for (const k of Object.keys(PERMISSION_LABELS)) all[k] = true;
    return all;
  }
  const defaults = new Set(ROLE_DEFAULTS[role] || []);
  for (const k of Object.keys(PERMISSION_LABELS)) {
    all[k] = PRESIDENT_ONLY.includes(k) ? false : (k in toggles ? !!toggles[k] : defaults.has(k));
  }
  return all;
}

// Quick check for the UI. Firestore Rules check the same thing on the server.
export function can(member, key) {
  if (!member || member.status === "removed" || member.status === "suspended") return false;
  if (member.role === "president") return true;
  return member.permissions?.[key] === true;
}

// ---------- Small DOM and navigation helpers ----------
export const $ = (sel) => document.querySelector(sel);

export function el(tag, attrs = {}, ...children) {
  const node = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k.startsWith("on") && typeof v === "function") node.addEventListener(k.slice(2), v);
    else if (k === "class") node.className = v;
    else if (v !== undefined && v !== null && v !== false) node.setAttribute(k, v === true ? "" : v);
  }
  for (const c of children.flat()) {
    if (c === null || c === undefined || c === false) continue;
    node.append(c instanceof Node ? c : document.createTextNode(String(c)));
  }
  return node;
}

export function toast(text) {
  let t = document.getElementById("toast");
  if (!t) {
    t = el("div", { id: "toast", class: "toast", role: "status" });
    document.body.append(t);
  }
  t.textContent = text;
  t.classList.add("show");
  clearTimeout(t._timer);
  t._timer = setTimeout(() => t.classList.remove("show"), 3500);
}

export function banglaError(e) {
  const map = {
    "auth/invalid-email": "ইমেইল ঠিক নেই।",
    "auth/user-not-found": "ইমেইল বা পাসওয়ার্ড ভুল।",
    "auth/wrong-password": "ইমেইল বা পাসওয়ার্ড ভুল।",
    "auth/invalid-credential": "ইমেইল বা পাসওয়ার্ড ভুল।",
    "auth/email-already-in-use": "এই ইমেইল দিয়ে আগে অ্যাকাউন্ট খোলা হয়েছে।",
    "auth/weak-password": "পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।",
    "auth/network-request-failed": "ইন্টারনেট সংযোগ পাওয়া যায়নি। আবার চেষ্টা করুন।",
    "permission-denied": "এই কাজের অনুমতি নেই।",
    "unavailable": "ইন্টারনেট সংযোগ পাওয়া যায়নি। আবার চেষ্টা করুন।",
  };
  if (e && e.code && map[e.code]) return map[e.code];
  if (e && e.message && !(e.code || "").startsWith("auth/")) return e.message;
  return "কিছু একটা সমস্যা হয়েছে। আবার চেষ্টা করুন।";
}

export const param = (name) => new URLSearchParams(location.search).get(name);
export function go(page, params = {}) {
  const q = new URLSearchParams(params).toString();
  location.href = page + (q ? "?" + q : "");
}

export function fmtDate(v) {
  const d = v && v.toDate ? v.toDate() : (v instanceof Date ? v : null);
  return d ? d.toLocaleString("bn-BD", { dateStyle: "medium", timeStyle: "short" }) : "—";
}

// ---------- Login ----------
export const onUser = (cb) => onAuthStateChanged(auth, cb);
export const uid = () => (auth.currentUser ? auth.currentUser.uid : null);
export const login = (email, pw) => signInWithEmailAndPassword(auth, email.trim(), pw);
export const signup = (email, pw) => createUserWithEmailAndPassword(auth, email.trim(), pw);
export const loginWithGoogle = () => signInWithPopup(auth, new GoogleAuthProvider());
export const resetPassword = (email) => sendPasswordResetEmail(auth, email.trim());
export const logout = () => fbSignOut(auth);

// ---------- Foundation ID ----------
export function generateId() {
  const L = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
  const r = crypto.getRandomValues(new Uint32Array(9));
  let p = "";
  for (let i = 0; i < 3; i++) p += L[r[i] % 26];
  let d = "";
  for (let i = 3; i < 9; i++) d += String(r[i] % 10);
  return `${p}-${d}`;
}

export function normalizeId(input) {
  const v = (input || "").trim().toUpperCase();
  if (!ID_PATTERN.test(v)) {
    throw new Error("আইডির ফরম্যাট হবে FND-204851 এর মতো (৩টি ইংরেজি অক্ষর, হাইফেন, ৬টি সংখ্যা)।");
  }
  return v;
}

// ---------- Foundations ----------
export async function createFoundation({ name, address = "", description = "", chosenId = "" }) {
  const u = uid();
  if (!u) throw new Error("প্রথমে লগইন করুন।");
  if (!name.trim()) throw new Error("ফাউন্ডেশনের নাম লিখুন।");
  const id = chosenId.trim() ? normalizeId(chosenId) : generateId();
  await runTransaction(db, async (tx) => {
    const idxRef = doc(db, "foundationIdIndex", id);
    if ((await tx.get(idxRef)).exists()) {
      throw new Error("এই ফাউন্ডেশন ID আগে থেকেই ব্যবহৃত হয়েছে। অন্য ID দিন।");
    }
    tx.set(idxRef, { createdBy: u });
    tx.set(doc(db, "foundations", id), {
      name: name.trim(), address: address.trim(), description: description.trim(),
      createdBy: u, status: "active", createdAt: serverTimestamp(),
    });
    tx.set(doc(db, "foundations", id, "members", u), {
      role: "president", status: "active", fullName: auth.currentUser.displayName || "",
      permissions: buildPermissions("president"), joinedAt: serverTimestamp(),
    });
    tx.set(doc(db, "users", u, "memberships", id), { role: "president", foundationName: name.trim() });
  });
  return id;
}

export async function getFoundation(fid) {
  const s = await getDoc(doc(db, "foundations", fid));
  return s.exists() ? s.data() : null;
}

export function watchMemberships(cb) {
  return onSnapshot(collection(db, "users", uid(), "memberships"),
    (s) => cb(s.docs.map((d) => ({ fid: d.id, ...d.data() }))));
}

// ---------- Members ----------
export const memberRef = (fid, u) => doc(db, "foundations", fid, "members", u);

export function watchMember(fid, u, cb) {
  return onSnapshot(memberRef(fid, u), (s) => cb(s.exists() ? s.data() : null));
}

export async function sumMyDeposits(fid, u) {
  const q = query(collection(db, "foundations", fid, "deposits"),
    where("memberUid", "==", u), where("status", "==", "approved"));
  const s = await getDocs(q);
  return s.docs.reduce((t, d) => t + Number(d.data().amount || 0), 0);
}

// ---------- Applications ----------
export async function getApplication(fid, u) {
  const s = await getDoc(doc(db, "foundations", fid, "applications", u));
  return s.exists() ? s.data() : null;
}

export async function applyToFoundation(fid, f) {
  const u = uid();
  if (!u) throw new Error("প্রথমে লগইন করুন।");
  if (!f.fullName.trim() || !f.mobile.trim()) throw new Error("পূর্ণ নাম ও মোবাইল নম্বর লিখুন।");
  await setDoc(doc(db, "foundations", fid, "applications", u), {
    fullName: f.fullName.trim(), mobile: f.mobile.trim(), email: (f.email || "").trim(),
    address: (f.address || "").trim(), facebookLink: (f.facebookLink || "").trim(),
    messengerLink: (f.messengerLink || "").trim(), referrer: (f.referrer || "").trim(),
    intro: (f.intro || "").trim(), status: "pending", submittedAt: serverTimestamp(),
  });
}

export function watchPendingApplications(fid, cb) {
  const q = query(collection(db, "foundations", fid, "applications"), where("status", "==", "pending"));
  return onSnapshot(q, (s) => cb(s.docs.map((d) => ({ id: d.id, ...d.data() }))));
}

export async function approveApplication(fid, foundationName, app) {
  const batch = writeBatch(db);
  const u = app.id;
  batch.set(memberRef(fid, u), {
    role: "member", status: "inactive", fullName: app.fullName || "",
    permissions: buildPermissions("member"), joinedAt: serverTimestamp(),
  });
  batch.set(doc(db, "foundations", fid, "memberContacts", u), {
    mobile: app.mobile || "", email: app.email || "", address: app.address || "",
    facebookLink: app.facebookLink || "", messengerLink: app.messengerLink || "", note: "",
  });
  batch.set(doc(db, "users", u, "memberships", fid), { role: "member", foundationName });
  batch.update(doc(db, "foundations", fid, "applications", u), {
    status: "approved", decidedBy: uid(), decidedAt: serverTimestamp(),
  });
  await batch.commit();
  await safeNotify(fid, { type: "membership", title: "সদস্য আবেদন অনুমোদিত",
    body: "আপনার সদস্য আবেদন অনুমোদিত হয়েছে। সদস্যপদ সক্রিয় করতে ১০০ টাকা জমা দিন।", onlyUids: [u] });
}

export async function rejectApplication(fid, appId) {
  await updateDoc(doc(db, "foundations", fid, "applications", appId), {
    status: "rejected", decidedBy: uid(), decidedAt: serverTimestamp(),
  });
  await safeNotify(fid, { type: "membership", title: "সদস্য আবেদন প্রত্যাখ্যাত",
    body: "দুঃখিত, আপনার সদস্য আবেদন এই মুহূর্তে অনুমোদিত হয়নি।", onlyUids: [appId] });
}

// ================= Phase B: finance, members, notices, meetings, settings =================
import { addDoc, deleteDoc, limit, Timestamp, arrayUnion } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js";
import { getMessaging, getToken } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging.js";
import { getFunctions, httpsCallable } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-functions.js";

const fns = getFunctions(app);
const callFn = async (name, data) => (await httpsCallable(fns, name)(data)).data;

export const PANEL_KEYS = ["members", "applications", "deposits", "expenses", "finance", "notices", "meetings", "settings", "audit"];
export const PANEL_LABELS = {
  members: "সদস্য ব্যবস্থাপনা", applications: "সদস্য আবেদন", deposits: "জমা এন্ট্রি", expenses: "খরচ",
  finance: "তহবিল ও প্রকল্প", notices: "নোটিশ", meetings: "মিটিং", settings: "ফাউন্ডেশন সেটিংস", audit: "অডিট লগ",
};
export const NOTICE_CATEGORIES = ["Membership", "Deposit", "Expense", "Meeting", "Announcement", "Project", "Voting", "Other"];
export const CATEGORY_LABELS = {
  Membership: "সদস্যপদ", Deposit: "জমা", Expense: "খরচ", Meeting: "মিটিং", Announcement: "ঘোষণা",
  Project: "প্রকল্প", Voting: "ভোট", Other: "অন্যান্য",
};
export const METHODS = ["Cash", "bKash", "Nagad", "Rocket"];

export const sumOf = (rows) => rows.reduce((t, r) => t + Number(r.amount || 0), 0);

export async function listDocs(segments, ...constraints) {
  const s = await getDocs(query(collection(db, ...segments), ...constraints));
  return s.docs.map((d) => ({ id: d.id, ...d.data() }));
}

export async function getMember(fid, u) {
  const s = await getDoc(memberRef(fid, u));
  return s.exists() ? { id: u, ...s.data() } : null;
}
export const listMembers = (fid) => listDocs(["foundations", fid, "members"]);

export async function writeAudit(fid, action, { targetUid = "", before = {}, after = {} } = {}) {
  const u = uid();
  if (!u) return;
  await addDoc(collection(db, "foundations", fid, "auditLogs"),
    { byUid: u, action, targetUid, before, after, at: serverTimestamp() });
}

// ---------- OTP and sensitive actions (checked again by Firestore Rules) ----------
export const requestOtp = (fid) => callFn("requestSensitiveOtp", { fid });
export const verifyOtp = (fid, code) => callFn("verifySensitiveOtp", { fid, code });
export const changeFoundationId = (fid, newId) => callFn("changeFoundationId", { fid, newId });

export function injectStyles() {
  if (document.getElementById("shared-style")) return;
  document.head.append(el("style", { id: "shared-style" }, `
    .modal-bg{position:fixed;inset:0;background:rgba(0,0,0,.45);display:flex;align-items:center;justify-content:center;padding:16px;z-index:20}
    .sheet{background:#fff;border-radius:14px;padding:18px;width:100%;max-width:380px}
    .sheet input{width:100%;font:inherit;font-size:18px;padding:10px;border:1px solid #bcd3bc;border-radius:10px;margin-top:8px}
  `));
}

export function requireOtp(fid) {
  injectStyles();
  return new Promise(async (resolve) => {
    try { await requestOtp(fid); } catch (e) { toast(banglaError(e)); return resolve(false); }
    const input = el("input", { inputmode: "numeric", maxlength: "6", placeholder: "৬ সংখ্যার কোড" });
    const done = (v) => { bg.remove(); resolve(v); };
    const bg = el("div", { class: "modal-bg" }, el("div", { class: "sheet" },
      el("h2", {}, "নিরাপত্তা কোড"),
      el("p", { class: "muted" }, "আপনার ইমেইলে ৬ সংখ্যার কোড পাঠানো হয়েছে। কোডটি লিখুন।"),
      input,
      el("button", { type: "button", onclick: async () => {
        try { await verifyOtp(fid, input.value.trim()); done(true); } catch (e) { toast(banglaError(e)); }
      } }, "যাচাই করুন"),
      el("button", { type: "button", class: "ghost", onclick: () => done(false) }, "বাতিল"),
    ));
    document.body.append(bg);
  });
}

// ---------- Members ----------
export async function getContacts(fid, u) {
  const s = await getDoc(doc(db, "foundations", fid, "memberContacts", u));
  return s.exists() ? s.data() : {};
}

export async function editMember(fid, u, { fullName, ...contacts }) {
  if (fullName !== undefined) await updateDoc(memberRef(fid, u), { fullName });
  await setDoc(doc(db, "foundations", fid, "memberContacts", u), contacts, { merge: true });
  await writeAudit(fid, "member.profile.update", { targetUid: u, after: { fullName, ...contacts } });
}

export async function setMemberStatus(fid, u, status) {
  await updateDoc(memberRef(fid, u), { status, statusUpdatedAt: serverTimestamp() });
  await writeAudit(fid, "member.status", { targetUid: u, after: { status } });
}

export async function setMemberPanel(fid, u, keys) {
  await updateDoc(memberRef(fid, u), { panel: keys });
  await writeAudit(fid, "member.panel", { targetUid: u, after: { panel: keys } });
}

// President only, after OTP. Rules require otpOk for these writes.
export async function setMemberRole(fid, u, role, permissions) {
  const batch = writeBatch(db);
  batch.update(memberRef(fid, u), { role, permissions });
  batch.update(doc(db, "users", u, "memberships", fid), { role });
  await batch.commit();
  await writeAudit(fid, "member.role", { targetUid: u, after: { role } });
  await safeNotify(fid, { type: "role", title: "আপনার পদ বদলানো হয়েছে", body: "নতুন পদ: " + (ROLE_LABELS[role] || role), onlyUids: [u] });
}

export async function removeMember(fid, u) {
  const batch = writeBatch(db);
  batch.update(memberRef(fid, u), { status: "removed", permissions: {}, removedAt: serverTimestamp() });
  batch.delete(doc(db, "users", u, "memberships", fid));
  await batch.commit();
  await writeAudit(fid, "member.remove", { targetUid: u, after: { status: "removed" } });
}

// ---------- Deposits ----------
export async function recordDeposit(fid, { memberUid, amount, method, txnId = "", fund = "general", note = "" }) {
  const value = Number(amount);
  if (!memberUid) throw new Error("সদস্য নির্বাচন করুন।");
  if (!(value > 0)) throw new Error("জমার পরিমাণ শূন্যের বেশি হতে হবে।");
  await addDoc(collection(db, "foundations", fid, "deposits"), {
    memberUid, amount: value, method, txnId: txnId.trim(), fund, note: note.trim(),
    enteredBy: uid(), status: "approved", date: serverTimestamp(),
  });
  // Activation: when the approved total reaches 100, the member becomes active.
  const total = await sumMyDeposits(fid, memberUid);
  const m = await getMember(fid, memberUid);
  if (m && m.status === "inactive" && total >= ACTIVATION_AMOUNT) {
    await updateDoc(memberRef(fid, memberUid), { status: "active" });
  }
  await writeAudit(fid, "deposit.create", { targetUid: memberUid, after: { amount: value, fund, method } });
  await safeNotify(fid, { type: "deposit", title: "জমা রেকর্ড করা হয়েছে", body: `${value} টাকা (${method})`, onlyUids: [memberUid] });
}

export async function cancelDeposit(fid, depId) {
  await updateDoc(doc(db, "foundations", fid, "deposits", depId),
    { status: "cancelled", note: "বাতিল করা হয়েছে" });
  await writeAudit(fid, "deposit.cancel", { after: { depositId: depId } });
}

// ---------- Expenses ----------
export async function addExpense(fid, { name, amount, projectId = "", description = "" }) {
  const value = Number(amount);
  if (!name.trim()) throw new Error("খরচের নাম লিখুন।");
  if (!(value > 0)) throw new Error("সঠিক টাকার পরিমাণ লিখুন।");
  const ref = await addDoc(collection(db, "foundations", fid, "expenses"), {
    name: name.trim(), amount: value, projectId, description: description.trim(),
    enteredBy: uid(), date: serverTimestamp(),
  });
  await writeAudit(fid, "expense.create", { after: { name: name.trim(), amount: value, projectId } });
  return ref.id;
}

export async function updateExpense(fid, id, changes, before) {
  await updateDoc(doc(db, "foundations", fid, "expenses", id),
    { ...changes, lastEditedBy: uid(), lastEditedAt: serverTimestamp() });
  await writeAudit(fid, "expense.update", { before, after: changes });
}

// ---------- Funds and projects ----------
export async function computeFunds(fid) {
  const base = ["foundations", fid];
  const [deps, exps, trs, projs] = await Promise.all([
    listDocs([...base, "deposits"], where("status", "==", "approved")),
    listDocs([...base, "expenses"]),
    listDocs([...base, "transfers"]),
    listDocs([...base, "projects"]),
  ]);
  const generalIncome = sumOf(deps.filter((d) => (d.fund || "general") === "general"));
  const others = sumOf(exps.filter((e) => !e.projectId));
  const generalOut = sumOf(trs);
  const projects = {};
  for (const p of projs) {
    const income = sumOf(deps.filter((d) => d.fund === p.id));
    const moved = sumOf(trs.filter((t) => t.to === p.id));
    const spent = sumOf(exps.filter((e) => e.projectId === p.id));
    projects[p.id] = { name: p.name || p.id, income: income + moved, spent, balance: income + moved - spent };
  }
  return {
    generalIncome,
    others,
    generalBalance: generalIncome - generalOut - others,
    projectList: projs.map((p) => ({ id: p.id, name: p.name || p.id })),
    projects,
  };
}

// ---------- Notifications (this user's inbox) ----------
export function watchNotifications(cb) {
  return onSnapshot(
    query(collection(db, "users", uid(), "notifications"), orderBy("createdAt", "desc"), limit(100)),
    (s) => cb(s.docs.map((d) => ({ id: d.id, ...d.data() }))),
  );
}

export const markRead = (id) => updateDoc(doc(db, "users", uid(), "notifications", id), { read: true });

// ---------- Push (needs a Web Push key from Firebase Console > Cloud Messaging) ----------
export const VAPID_KEY = "PASTE_WEB_PUSH_VAPID_KEY";

export async function enablePush() {
  if (!("Notification" in window) || !("serviceWorker" in navigator)) {
    throw new Error("এই ব্রাউজারে পুশ নোটিফিকেশন সমর্থিত নয়।");
  }
  if (String(VAPID_KEY).startsWith("PASTE")) {
    throw new Error("পুশ নোটিফিকেশনের কী এখনো বসানো হয়নি।");
  }
  const perm = await Notification.requestPermission();
  if (perm !== "granted") throw new Error("নোটিফিকেশনের অনুমতি দেওয়া হয়নি।");
  const reg = await navigator.serviceWorker.register("firebase-messaging-sw.js");
  const token = await getToken(getMessaging(app), { vapidKey: VAPID_KEY, serviceWorkerRegistration: reg });
  await setDoc(doc(db, "users", uid()), { fcmTokens: arrayUnion(token) }, { merge: true });
}
