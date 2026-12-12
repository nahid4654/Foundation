// connector.js: the one shared module for every page.
// Fill firebaseConfig from Firebase Console > Project settings > Your apps > Web app.
import { initializeApp } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-app.js";
import {
  getAuth, onAuthStateChanged, signInWithEmailAndPassword, createUserWithEmailAndPassword,
  signInWithPopup, GoogleAuthProvider, sendPasswordResetEmail, signOut as fbSignOut,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-auth.js";
import {
  getFirestore, doc, getDoc, setDoc, updateDoc, addDoc, deleteDoc, collection, getDocs, query, where,
  onSnapshot, orderBy, limit, runTransaction, serverTimestamp, writeBatch, arrayUnion, increment, Timestamp,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js";
import { getFunctions, httpsCallable } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-functions.js";
import { getStorage, ref as storageRef, uploadBytes } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-storage.js";
import { getMessaging, getToken } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging.js";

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
const storage = getStorage(app);
const fns = getFunctions(app);
const callFn = async (name, data) => (await httpsCallable(fns, name)(data)).data;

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
  if (!member || member.status !== "active") return false;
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
    "auth/popup-closed-by-user": "লগইন উইন্ডো বন্ধ হয়ে গেছে।",
    "permission-denied": "এই কাজের অনুমতি নেই।",
    "functions/permission-denied": "এই কাজের অনুমতি নেই।",
    "unavailable": "ইন্টারনেট সংযোগ পাওয়া যায়নি। আবার চেষ্টা করুন।",
  };
  if (e && e.code && map[e.code]) return map[e.code];
  if (e && e.message && !String(e.code || "").startsWith("auth/")) return e.message;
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

export const sumOf = (rows) => rows.reduce((t, r) => t + Number(r.amount || 0), 0);

// ---------- Login ----------
export const onUser = (cb) => onAuthStateChanged(auth, cb);
export const uid = () => (auth.currentUser ? auth.currentUser.uid : null);
export const login = (email, pw) => signInWithEmailAndPassword(auth, email.trim(), pw);
export const signup = (email, pw) => createUserWithEmailAndPassword(auth, email.trim(), pw);
export const loginWithGoogle = () => signInWithPopup(auth, new GoogleAuthProvider());
export const resetPassword = (email) => sendPasswordResetEmail(auth, email.trim());
export const logout = () => fbSignOut(auth);

// ---------- Firestore helpers ----------
export async function listDocs(segments, ...constraints) {
  const s = await getDocs(query(collection(db, ...segments), ...constraints));
  return s.docs.map((d) => ({ id: d.id, ...d.data() }));
}

// Audit entries must not contain undefined values (Firestore rejects them).
const noUndef = (o) => Object.fromEntries(Object.entries(o || {}).filter(([, v]) => v !== undefined));

export async function writeAudit(fid, action, { targetUid = "", before = {}, after = {} } = {}) {
  const u = uid();
  if (!u) return;
  await addDoc(collection(db, "foundations", fid, "auditLogs"),
    { byUid: u, action, targetUid, before: noUndef(before), after: noUndef(after), at: serverTimestamp() });
}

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
      createdBy: u, status: "active", createdAt: serverTimestamp(), memberCount: 1,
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
    (s) => cb(s.docs.map((d) => ({ fid: d.id, ...d.data() }))),
    (e) => toast(banglaError(e)));
}

export async function updateFoundationSettings(fid, { name, address = "", description = "" }) {
  if (!String(name || "").trim()) throw new Error("ফাউন্ডেশনের নাম লিখুন।");
  const clean = { name: name.trim(), address: String(address).trim(), description: String(description).trim() };
  await updateDoc(doc(db, "foundations", fid), clean);
  // Keep every member's home-screen name in step with the foundation name.
  const members = (await listMembers(fid)).filter((m) => m.status !== "removed");
  for (let i = 0; i < members.length; i += 400) {
    const batch = writeBatch(db);
    for (const m of members.slice(i, i + 400)) {
      batch.set(doc(db, "users", m.id, "memberships", fid), { foundationName: clean.name }, { merge: true });
    }
    await batch.commit();
  }
  await writeAudit(fid, "foundation.settings", { after: clean });
}

export async function setFoundationStatus(fid, status) {
  if (!["active", "suspended"].includes(status)) throw new Error("অবস্থা সঠিক নয়।");
  await updateDoc(doc(db, "foundations", fid), { status });
  await writeAudit(fid, "foundation.status", { after: { status } });
}

// ---------- Members ----------
export const memberRef = (fid, u) => doc(db, "foundations", fid, "members", u);

export function watchMember(fid, u, cb) {
  return onSnapshot(memberRef(fid, u), (s) => cb(s.exists() ? s.data() : null),
    (e) => toast(banglaError(e)));
}

export async function getMember(fid, u) {
  const s = await getDoc(memberRef(fid, u));
  return s.exists() ? { id: u, ...s.data() } : null;
}
export const listMembers = (fid) => listDocs(["foundations", fid, "members"]);

export async function getContacts(fid, u) {
  const s = await getDoc(doc(db, "foundations", fid, "memberContacts", u));
  return s.exists() ? s.data() : {};
}

export async function editMember(fid, u, { fullName, ...contacts }) {
  if (fullName !== undefined && fullName.trim() !== "") {
    await updateDoc(memberRef(fid, u), { fullName: fullName.trim() });
  }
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
}

export async function removeMember(fid, u) {
  const batch = writeBatch(db);
  batch.update(memberRef(fid, u), { status: "removed", permissions: {}, removedAt: serverTimestamp() });
  batch.delete(doc(db, "users", u, "memberships", fid));
  batch.update(doc(db, "foundations", fid), { memberCount: increment(-1) });
  await batch.commit();
  await writeAudit(fid, "member.remove", { targetUid: u, after: { status: "removed" } });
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

// ---------- Applications ----------
export async function getApplication(fid, u) {
  const s = await getDoc(doc(db, "foundations", fid, "applications", u));
  return s.exists() ? s.data() : null;
}

export async function applyToFoundation(fid, f) {
  const u = uid();
  if (!u) throw new Error("প্রথমে লগইন করুন।");
  if (!f.fullName.trim() || !f.mobile.trim()) throw new Error("পূর্ণ নাম ও মোবাইল নম্বর লিখুন।");
  let photoPath = "";
  if (f.photo) {
    if (!f.photo.type.startsWith("image/")) throw new Error("প্রোফাইল ছবি হিসেবে শুধু ছবি দিন।");
    if (f.photo.size > 5 * 1024 * 1024) throw new Error("প্রোফাইল ছবির আকার ৫ MB-এর বেশি হতে পারবে না।");
    const safe = f.photo.name.replace(/[^A-Za-z0-9._-]/g, "_");
    photoPath = `foundations/${fid}/applications/${u}/profile-${Date.now()}-${safe}`;
    await uploadBytes(storageRef(storage, photoPath), f.photo, { contentType: f.photo.type });
  }
  await setDoc(doc(db, "foundations", fid, "applications", u), {
    photoPath,
    fullName: f.fullName.trim(), mobile: f.mobile.trim(), email: (f.email || "").trim(),
    address: (f.address || "").trim(), facebookLink: (f.facebookLink || "").trim(),
    messengerLink: (f.messengerLink || "").trim(), referrer: (f.referrer || "").trim(),
    intro: (f.intro || "").trim(), status: "pending", submittedAt: serverTimestamp(),
  });
}

export function watchPendingApplications(fid, cb) {
  const q = query(collection(db, "foundations", fid, "applications"), where("status", "==", "pending"));
  return onSnapshot(q, (s) => cb(s.docs.map((d) => ({ id: d.id, ...d.data() }))),
    (e) => toast(banglaError(e)));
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
  batch.update(doc(db, "foundations", fid), { memberCount: increment(1) });
  await batch.commit();
  await writeAudit(fid, "application.approve", { targetUid: u });
}

export async function rejectApplication(fid, appId) {
  await updateDoc(doc(db, "foundations", fid, "applications", appId), {
    status: "rejected", decidedBy: uid(), decidedAt: serverTimestamp(),
  });
  await writeAudit(fid, "application.reject", { targetUid: appId });
}

// ---------- Deposits ----------
export async function myDeposits(fid, u) {
  return listDocs(["foundations", fid, "deposits"], where("memberUid", "==", u));
}

export async function sumMyDeposits(fid, u) {
  const deps = await myDeposits(fid, u);
  return sumOf(deps.filter((d) => d.status === "approved"));
}

export async function recordDeposit(fid, { memberUid, amount, method, txnId = "", fund = "general", note = "" }) {
  const value = Number(amount);
  if (!memberUid) throw new Error("সদস্য নির্বাচন করুন।");
  if (!(value > 0)) throw new Error("জমার পরিমাণ শূন্যের বেশি হতে হবে।");
  await addDoc(collection(db, "foundations", fid, "deposits"), {
    memberUid, amount: value, method, txnId: txnId.trim(), fund, note: note.trim(),
    enteredBy: uid(), status: "approved", date: serverTimestamp(),
  });
  // Activation: when the approved total reaches 100, an inactive member becomes active.
  const total = await sumMyDeposits(fid, memberUid);
  const m = await getMember(fid, memberUid);
  if (m && m.status === "inactive" && total >= ACTIVATION_AMOUNT) {
    await updateDoc(memberRef(fid, memberUid), { status: "active", statusUpdatedAt: serverTimestamp() });
  }
  await writeAudit(fid, "deposit.create", { targetUid: memberUid, after: { amount: value, fund, method } });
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
  await writeAudit(fid, "expense.update", { before: { name: before?.name, amount: before?.amount, projectId: before?.projectId }, after: changes });
}

export async function uploadExpenseBill(fid, expId, file) {
  if (!file) return null;
  if (!(file.type.startsWith("image/") || file.type === "application/pdf")) {
    throw new Error("শুধু ছবি বা PDF ফাইল দিন।");
  }
  if (file.size > 5 * 1024 * 1024) throw new Error("ফাইলের আকার ৫ MB-এর বেশি হতে পারবে না।");
  const safe = file.name.replace(/[^A-Za-z0-9._-]/g, "_");
  const path = `foundations/${fid}/expenses/${expId}/${Date.now()}-${safe}`;
  await uploadBytes(storageRef(storage, path), file, { contentType: file.type });
  await updateDoc(doc(db, "foundations", fid, "expenses", expId), {
    attachments: arrayUnion(path), lastEditedBy: uid(), lastEditedAt: serverTimestamp(),
  });
  return path;
}

// Bill links are short-lived signed URLs issued by the server after a permission check.
export async function getBillUrl(fid, path) {
  return (await callFn("getExpenseBillUrl", { fid, path })).url;
}

// ---------- Projects and funds ----------
export async function listProjects(fid) {
  return listDocs(["foundations", fid, "projects"]);
}

export async function computeFunds(fid) {
  const base = ["foundations", fid];
  const [deps, exps, trs, projs] = await Promise.all([
    listDocs([...base, "deposits"], where("status", "==", "approved")),
    listDocs([...base, "expenses"]),
    listDocs([...base, "transfers"]),
    listDocs([...base, "projects"]),
  ]);
  const generalIncome = sumOf(deps.filter((d) => (d.fund || "general") === "general"));
  const transfersOut = sumOf(trs);
  const others = sumOf(exps.filter((e) => !e.projectId));
  const projectExpense = sumOf(exps.filter((e) => !!e.projectId));
  const projects = {};
  const projectList = [];
  for (const p of projs) {
    const income = sumOf(deps.filter((d) => d.fund === p.id));
    const transferIn = sumOf(trs.filter((t) => t.to === p.id));
    const expense = sumOf(exps.filter((e) => e.projectId === p.id));
    projects[p.id] = {
      name: p.name || p.id, goal: Number(p.goal || 0), status: p.status || "open",
      income, transferIn, expense, balance: income + transferIn - expense,
    };
    projectList.push({ id: p.id, name: p.name || p.id, status: p.status || "open" });
  }
  return {
    generalIncome,
    transfersOut,
    others,
    totalIncome: sumOf(deps),
    totalExpense: others + projectExpense,
    generalBalance: generalIncome - transfersOut - others,
    projectList,
    projects,
  };
}

export async function createProject(fid, { name, goal = 0, description = "", location = "", beneficiaries = 0, startDate = "", endDate = "", progress = 0 }) {
  if (!String(name || "").trim()) throw new Error("প্রকল্পের নাম লিখুন।");
  const g = Number(goal) || 0;
  if (g < 0) throw new Error("লক্ষ্যমাত্রা ঋণাত্মক হতে পারে না।");
  const ref = await addDoc(collection(db, "foundations", fid, "projects"), {
    ...projectFields({ name, goal: g, description, location, beneficiaries, startDate, endDate, progress }),
    status: "open", createdBy: uid(), createdAt: serverTimestamp(),
  });
  await writeAudit(fid, "project.create", { after: { projectId: ref.id, name: String(name).trim(), goal: g } });
  return ref.id;
}

// Only the fields the President sets. Progress is entered manually (0-100).
function projectFields({ name, goal, description, location, beneficiaries, startDate, endDate, progress }) {
  const pct = Math.min(100, Math.max(0, Math.round(Number(progress) || 0)));
  const out = {
    name: String(name || "").trim(),
    goal: Number(goal) || 0,
    description: String(description || "").trim(),
    location: String(location || "").trim(),
    beneficiaries: Math.max(0, Math.round(Number(beneficiaries) || 0)),
    progress: pct,
  };
  if (startDate) out.startDate = Timestamp.fromDate(new Date(startDate));
  if (endDate) out.endDate = Timestamp.fromDate(new Date(endDate));
  return out;
}

export async function updateProject(fid, pid, values) {
  if (!String(values.name || "").trim()) throw new Error("প্রকল্পের নাম লিখুন।");
  await updateDoc(doc(db, "foundations", fid, "projects", pid), projectFields(values));
  await writeAudit(fid, "project.update", { after: { projectId: pid, name: String(values.name).trim() } });
}

export async function closeProject(fid, pid) {
  await updateDoc(doc(db, "foundations", fid, "projects", pid), { status: "closed", closedAt: serverTimestamp() });
  await writeAudit(fid, "project.close", { after: { projectId: pid } });
}

// General fund -> project. Recorded as an internal transfer, not income or expense.
export async function transferToProject(fid, projectId, amount) {
  const value = Number(amount);
  if (!(value > 0)) throw new Error("স্থানান্তরের পরিমাণ শূন্যের বেশি হতে হবে।");
  const p = await getDoc(doc(db, "foundations", fid, "projects", projectId));
  if (!p.exists() || p.data().status === "closed") throw new Error("প্রকল্পটি পাওয়া যায়নি বা বন্ধ হয়ে গেছে।");
  const f = await computeFunds(fid);
  if (value > f.generalBalance) {
    throw new Error(`সাধারণ তহবিলে পর্যাপ্ত ব্যালেন্স নেই (বর্তমান: ${f.generalBalance} টাকা)।`);
  }
  const ref = await addDoc(collection(db, "foundations", fid, "transfers"), {
    from: "general", to: projectId, amount: value, byUid: uid(), date: serverTimestamp(),
  });
  await writeAudit(fid, "transfer.create", { after: { transferId: ref.id, to: projectId, amount: value } });
}

// ---------- Notices ----------
export async function publishNotice(fid, { title, body, category, audience = "all" }) {
  if (!String(title || "").trim()) throw new Error("নোটিশের শিরোনাম লিখুন।");
  if (!NOTICE_CATEGORIES.includes(category)) throw new Error("বিভাগ সঠিক নয়।");
  const me = await getMember(fid, uid());
  const ref = await addDoc(collection(db, "foundations", fid, "notices"), {
    title: title.trim(), body: String(body || "").trim(), category, audience,
    publisherUid: uid(), publisherName: me?.fullName || "",
    publishedAt: serverTimestamp(), date: serverTimestamp(),
  });
  await writeAudit(fid, "notice.publish", { after: { noticeId: ref.id, title: title.trim(), audience } });
  return ref.id;
}

// ---------- Meetings ----------
export async function createMeeting(fid, { title, when, location = "", onlineLink = "", description = "" }) {
  if (!String(title || "").trim()) throw new Error("মিটিংয়ের শিরোনাম লিখুন।");
  if (!(when instanceof Date) || isNaN(when)) throw new Error("মিটিংয়ের তারিখ ও সময় দিন।");
  const ref = await addDoc(collection(db, "foundations", fid, "meetings"), {
    title: title.trim(), date: Timestamp.fromDate(when), location: location.trim(),
    onlineLink: onlineLink.trim(), description: description.trim(),
    createdBy: uid(), createdAt: serverTimestamp(),
  });
  await writeAudit(fid, "meeting.create", { after: { meetingId: ref.id, title: title.trim() } });
  return ref.id;
}

// ---------- Votes ----------
export const voteIsOpen = (v) => !v.closed && !!v.deadline && v.deadline.toMillis() > Date.now();

export function watchVotes(fid, cb) {
  return onSnapshot(query(collection(db, "foundations", fid, "votes"), orderBy("createdAt", "desc"), limit(100)),
    (s) => cb(s.docs.map((d) => ({ id: d.id, ...d.data() }))),
    (e) => toast(banglaError(e)));
}

export async function createVote(fid, { question, options, deadline, secret }) {
  const q = String(question || "").trim();
  const opts = (options || []).map((o) => String(o).trim()).filter(Boolean);
  if (!q) throw new Error("ভোটের প্রশ্ন লিখুন।");
  if (opts.length < 2) throw new Error("কমপক্ষে দুটি উত্তর লিখুন (প্রতি লাইনে একটি)।");
  if (!(deadline instanceof Date) || isNaN(deadline) || deadline.getTime() <= Date.now()) {
    throw new Error("ভবিষ্যতের একটি শেষ সময় দিন।");
  }
  const ref = await addDoc(collection(db, "foundations", fid, "votes"), {
    question: q, options: opts, deadline: Timestamp.fromDate(deadline), secret: !!secret,
    closed: false, resultsPublished: false, createdBy: uid(), createdAt: serverTimestamp(),
  });
  await writeAudit(fid, "vote.create", { after: { voteId: ref.id, secret: !!secret } });
  return ref.id;
}

async function getVote(fid, vid) {
  const s = await getDoc(doc(db, "foundations", fid, "votes", vid));
  if (!s.exists()) throw new Error("ভোটটি পাওয়া যায়নি।");
  return { id: vid, ...s.data() };
}

export async function myVoteStatus(fid, vid, secret) {
  const u = uid();
  const s = await getDoc(secret
    ? doc(db, "foundations", fid, "votes", vid, "voteReceipts", u)
    : doc(db, "foundations", fid, "votes", vid, "ballots", u));
  if (!s.exists()) return false;
  return secret ? s.data().used === true : true;
}

export async function castVote(fid, vid, secret, choice) {
  const u = uid();
  if (!u) throw new Error("প্রথমে লগইন করুন।");
  const v = await getVote(fid, vid);
  if (!voteIsOpen(v)) throw new Error("এই ভোট এখন চলছে না।");
  if (!Number.isInteger(choice) || choice < 0 || choice >= v.options.length) {
    throw new Error("সঠিক উত্তর বেছে নিন।");
  }
  if (secret) {
    // Step 1: a receipt marks that this member may vote once (kept separate from the choice).
    const rref = doc(db, "foundations", fid, "votes", vid, "voteReceipts", u);
    const r = await getDoc(rref);
    if (r.exists() && r.data().used) throw new Error("আপনি ইতোমধ্যে ভোট দিয়েছেন।");
    if (!r.exists()) await setDoc(rref, { used: false });
    // Step 2: the anonymous choice and the receipt update happen together, so a vote is counted once.
    const batch = writeBatch(db);
    batch.set(doc(collection(db, "foundations", fid, "votes", vid, "secretBallots")), { choice });
    batch.update(rref, { used: true });
    await batch.commit();
  } else {
    const bref = doc(db, "foundations", fid, "votes", vid, "ballots", u);
    if ((await getDoc(bref)).exists()) throw new Error("আপনি ইতোমধ্যে ভোট দিয়েছেন।");
    await setDoc(bref, { choice, castAt: serverTimestamp() });
  }
}

export async function tallyVote(fid, vid, secret, n) {
  const counts = Array(n).fill(0);
  const rows = await listDocs(["foundations", fid, "votes", vid, secret ? "secretBallots" : "ballots"]);
  for (const r of rows) {
    if (Number.isInteger(r.choice) && r.choice >= 0 && r.choice < n) counts[r.choice]++;
  }
  return counts;
}

export async function setVoteFlag(fid, vid, patch) {
  const allowed = {};
  if ("closed" in patch) allowed.closed = !!patch.closed;
  if ("resultsPublished" in patch) allowed.resultsPublished = !!patch.resultsPublished;
  if (!Object.keys(allowed).length) throw new Error("কোনো পরিবর্তন নেই।");
  await updateDoc(doc(db, "foundations", fid, "votes", vid), allowed);
  await writeAudit(fid, "vote.flag", { after: { voteId: vid, ...allowed } });
}

// ---------- Group chat (group only; no private chat exists) ----------
export function watchMessages(fid, cb) {
  return onSnapshot(query(collection(db, "foundations", fid, "messages"), orderBy("createdAt", "desc"), limit(200)),
    (s) => cb(s.docs.map((d) => ({ id: d.id, ...d.data() })).reverse()),
    (e) => toast(banglaError(e)));
}

export async function sendMessage(fid, text) {
  const t = String(text || "").trim();
  if (!t) throw new Error("বার্তা খালি রাখা যাবে না।");
  if (t.length > 2000) throw new Error("বার্তা ২০০০ অক্ষরের বেশি হতে পারবে না।");
  const me = await getMember(fid, uid());
  await addDoc(collection(db, "foundations", fid, "messages"), {
    text: t, senderUid: uid(), senderName: me?.fullName || "", createdAt: serverTimestamp(),
  });
}

export async function reportMessage(fid, msgId) {
  await updateDoc(doc(db, "foundations", fid, "messages", msgId), { reportedBy: arrayUnion(uid()) });
}

export async function deleteMessage(fid, msgId) {
  await deleteDoc(doc(db, "foundations", fid, "messages", msgId));
  await writeAudit(fid, "chat.message.delete", { after: { messageId: msgId } });
}

export async function setChatEnabled(fid, on) {
  await updateDoc(doc(db, "foundations", fid), { chatEnabled: !!on });
  await writeAudit(fid, "chat.toggle", { after: { chatEnabled: !!on } });
}

export async function setAutoDelete(fid, days) {
  const n = Math.max(0, Math.floor(Number(days) || 0));
  await updateDoc(doc(db, "foundations", fid), { autoDeleteDays: n });
  await writeAudit(fid, "chat.autodelete", { after: { autoDeleteDays: n } });
}

// ---------- Notifications (this user's inbox; written by Cloud Functions) ----------
export function watchNotifications(cb) {
  return onSnapshot(
    query(collection(db, "users", uid(), "notifications"), orderBy("createdAt", "desc"), limit(100)),
    (s) => cb(s.docs.map((d) => ({ id: d.id, ...d.data() }))),
    (e) => toast(banglaError(e)),
  );
}

export const markRead = (id) => updateDoc(doc(db, "users", uid(), "notifications", id), { read: true });

// ---------- Push (needs the Web Push key from Firebase Console > Cloud Messaging) ----------
export const VAPID_KEY = "PASTE_WEB_PUSH_VAPID_KEY";

export async function enablePush() {
  if (!("Notification" in window) || !("serviceWorker" in navigator)) {
    throw new Error("এই ব্রাউজারে পুশ নোটিফিকেশন সমর্থিত নয়।");
  }
  if (String(VAPID_KEY).startsWith("PASTE")) throw new Error("পুশ নোটিফিকেশনের কী এখনো বসানো হয়নি।");
  const perm = await Notification.requestPermission();
  if (perm !== "granted") throw new Error("নোটিফিকেশনের অনুমতি দেওয়া হয়নি।");
  const reg = await navigator.serviceWorker.register("firebase-messaging-sw.js");
  const token = await getToken(getMessaging(app), { vapidKey: VAPID_KEY, serviceWorkerRegistration: reg });
  await setDoc(doc(db, "users", uid()), { fcmTokens: arrayUnion(token) }, { merge: true });
}


// ================= Screen design (shared look for all app screens) =================
export const LOGO_SVG = `<svg viewBox="0 0 120 120" aria-hidden="true">
  <defs><linearGradient id="lg1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2E7D32"/><stop offset="1" stop-color="#1B5E20"/></linearGradient></defs>
  <circle cx="60" cy="60" r="58" fill="#fff"/>
  <circle cx="60" cy="60" r="52" fill="none" stroke="#2E7D32" stroke-width="3" stroke-dasharray="2 5" stroke-linecap="round"/>
  <g fill="url(#lg1)">
    <circle cx="36" cy="42" r="8"/><path d="M26 74 Q26 52 36 52 Q46 52 46 74 Z"/>
    <circle cx="60" cy="34" r="9"/><path d="M48 70 Q48 46 60 46 Q72 46 72 70 Z"/>
    <circle cx="84" cy="42" r="8"/><path d="M74 74 Q74 52 84 52 Q94 52 94 74 Z"/>
  </g>
  <path d="M18 80 Q60 112 102 80" stroke="#43A047" stroke-width="6" fill="none" stroke-linecap="round"/>
  <path d="M30 86 Q44 96 60 90 Q76 96 90 86" stroke="#66BB6A" stroke-width="4" fill="none" stroke-linecap="round"/>
  <path d="M14 92 Q22 84 30 92 Q22 98 14 92Z" fill="#81C784"/><path d="M106 92 Q98 84 90 92 Q98 98 106 92Z" fill="#81C784"/>
</svg>`;

export const HERO_SVG = `<svg viewBox="0 0 320 230" aria-hidden="true">
  <defs>
    <radialGradient id="hg" cx="50%" cy="45%" r="55%"><stop offset="0" stop-color="#E8F5E9"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
  </defs>
  <ellipse cx="160" cy="110" rx="150" ry="110" fill="url(#hg)"/>
  <g fill="#A5D6A7" opacity=".45"><circle cx="70" cy="60" r="2.5"/><circle cx="90" cy="48" r="2.5"/><circle cx="112" cy="58" r="2.5"/><circle cx="210" cy="50" r="2.5"/><circle cx="236" cy="66" r="2.5"/><circle cx="256" cy="46" r="2.5"/><circle cx="60" cy="92" r="2.5"/><circle cx="264" cy="96" r="2.5"/></g>
  <g>
    <circle cx="82" cy="78" r="14" fill="#2E7D32"/><path d="M62 128 Q62 96 82 96 Q102 96 102 128 Z" fill="#2E7D32"/>
    <circle cx="122" cy="62" r="16" fill="#1B5E20"/><path d="M100 124 Q100 84 122 84 Q144 84 144 124 Z" fill="#1B5E20"/>
    <circle cx="198" cy="62" r="16" fill="#43A047"/><path d="M176 124 Q176 84 198 84 Q220 84 220 124 Z" fill="#43A047"/>
    <circle cx="238" cy="78" r="14" fill="#2E7D32"/><path d="M218 128 Q218 96 238 96 Q258 96 258 128 Z" fill="#2E7D32"/>
    <circle cx="160" cy="88" r="18" fill="#66BB6A"/><path d="M134 148 Q134 102 160 102 Q186 102 186 148 Z" fill="#66BB6A"/>
  </g>
  <path d="M30 150 Q60 128 104 142 Q120 150 130 158 Q96 178 60 168 Q40 162 30 150Z" fill="#F4A261"/>
  <path d="M290 150 Q260 128 216 142 Q200 150 190 158 Q224 178 260 168 Q280 162 290 150Z" fill="#F4A261"/>
  <path d="M96 172 Q130 150 160 168 Q190 150 224 172 Q196 196 160 200 Q124 196 96 172Z" fill="#43A047"/>
  <path d="M108 180 Q160 160 212 180" stroke="#2E7D32" stroke-width="3" fill="none"/>
  <path d="M0 214 Q40 196 80 210 T160 208 T240 206 T320 200 L320 230 L0 230Z" fill="#C8E6C9"/>
  <path d="M0 226 Q60 206 120 222 T240 220 T320 218 L320 230 L0 230Z" fill="#A5D6A7"/>
  <g fill="#2E7D32" opacity=".85"><circle cx="22" cy="200" r="7"/><rect x="20" y="200" width="4" height="14" fill="#5D4037"/><circle cx="300" cy="198" r="8"/><rect x="298" y="198" width="4" height="16" fill="#5D4037"/></g>
</svg>`;

export const WAVE_TOP = `<svg class="wave" viewBox="0 0 420 60" preserveAspectRatio="none" aria-hidden="true"><path d="M0 0 Q210 70 420 0 L420 60 L0 60Z" fill="#fff"/></svg>`;

const ICON_PATHS = {
  back: '<path d="M15 5l-7 7 7 7" stroke="currentColor" stroke-width="2.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
  menu: '<path d="M4 7h16M4 12h16M4 17h16" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>',
  bell: '<path d="M6 16V11a6 6 0 0112 0v5l1.5 2h-15z M10 20a2 2 0 004 0" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  plus: '<path d="M12 5v14M5 12h14" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"/>',
  search: '<circle cx="11" cy="11" r="6.5" stroke="currentColor" stroke-width="2" fill="none"/><path d="M16 16l4 4" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>',
  qr: '<path d="M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round"/><rect x="8" y="8" width="8" height="8" rx="1" stroke="currentColor" stroke-width="2" fill="none"/>',
  building: '<path d="M3 21h18M5 21V9l7-5 7 5v12M9 21v-6h6v6" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  home: '<path d="M4 11l8-7 8 7v9h-5v-6H9v6H4z" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  mail: '<rect x="3" y="5" width="18" height="14" rx="2" stroke="currentColor" stroke-width="2" fill="none"/><path d="M3 7l9 6 9-6" stroke="currentColor" stroke-width="2" fill="none"/>',
  lock: '<rect x="5" y="11" width="14" height="10" rx="2" stroke="currentColor" stroke-width="2" fill="none"/><path d="M8 11V8a4 4 0 018 0v3" stroke="currentColor" stroke-width="2" fill="none"/>',
  eye: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z" stroke="currentColor" stroke-width="2" fill="none"/><circle cx="12" cy="12" r="3" stroke="currentColor" stroke-width="2" fill="none"/>',
  user: '<circle cx="12" cy="8" r="4" stroke="currentColor" stroke-width="2" fill="none"/><path d="M4 21c1-4 4-6 8-6s7 2 8 6" stroke="currentColor" stroke-width="2" fill="none"/>',
  phone: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 006 6L16 14l5 2v4a2 2 0 01-2 2A16 16 0 013 6a2 2 0 012-2z" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  pin: '<path d="M12 21s-7-6.5-7-12a7 7 0 0114 0c0 5.5-7 12-7 12z" stroke="currentColor" stroke-width="2" fill="none"/><circle cx="12" cy="9" r="2.5" stroke="currentColor" stroke-width="2" fill="none"/>',
  cal: '<rect x="4" y="5" width="16" height="15" rx="2" stroke="currentColor" stroke-width="2" fill="none"/><path d="M4 10h16M9 3v4M15 3v4" stroke="currentColor" stroke-width="2"/>',
  people: '<circle cx="9" cy="8" r="3.5" stroke="currentColor" stroke-width="2" fill="none"/><path d="M2.5 20c.6-3.5 3-5.5 6.5-5.5s5.9 2 6.5 5.5" stroke="currentColor" stroke-width="2" fill="none"/><circle cx="17" cy="9" r="2.8" stroke="currentColor" stroke-width="2" fill="none"/><path d="M16 14.5c3 0 4.8 1.8 5.3 4.5" stroke="currentColor" stroke-width="2" fill="none"/>',
  image: '<rect x="3" y="4" width="18" height="16" rx="2" stroke="currentColor" stroke-width="2" fill="none"/><circle cx="9" cy="9" r="2" fill="currentColor"/><path d="M4 18l5-5 4 4 3-3 4 4" stroke="currentColor" stroke-width="2" fill="none"/>',
  userplus: '<circle cx="10" cy="8" r="4" stroke="currentColor" stroke-width="2" fill="none"/><path d="M3 20c.6-3.5 3-5.5 7-5.5s6.4 2 7 5.5" stroke="currentColor" stroke-width="2" fill="none"/><path d="M19 8v6M16 11h6" stroke="currentColor" stroke-width="2"/>',
  folder: '<path d="M3 7a2 2 0 012-2h4l2 2h8a2 2 0 012 2v8a2 2 0 01-2 2H5a2 2 0 01-2-2z" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  check: '<circle cx="12" cy="12" r="9" stroke="currentColor" stroke-width="2" fill="none"/><path d="M8 12.5l2.5 2.5L16 9.5" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
  fb: '<circle cx="12" cy="12" r="9" fill="#1877F2"/><path d="M13.2 20v-6.4h2.1l.3-2.5h-2.4V9.6c0-.7.2-1.2 1.2-1.2h1.3V6.2c-.2 0-1-.1-1.9-.1-1.9 0-3.2 1.2-3.2 3.3v1.8H8.4v2.5h2.1V20z" fill="#fff"/>',
  msg: '<path d="M12 3a9 9 0 00-7.8 13.5L3 21l4.7-1.2A9 9 0 1012 3z" fill="#0084FF"/>',
  chat: '<path d="M4 5h16v11H9l-5 4z" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  camera: '<path d="M4 8h3l2-3h6l2 3h3v11H4z" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/><circle cx="12" cy="13" r="3.5" stroke="currentColor" stroke-width="2" fill="none"/>',
  pen: '<path d="M4 20h4L19 9l-4-4L4 16z" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/>',
  send: '<path d="M3 11l18-8-8 18-2-8z" fill="currentColor"/>',
  arrow: '<path d="M5 12h14M13 6l6 6-6 6" stroke="currentColor" stroke-width="2.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
  arrowL: '<path d="M19 12H5M11 6l-6 6 6 6" stroke="currentColor" stroke-width="2.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
  logout: '<path d="M10 4H5v16h5M15 8l4 4-4 4M19 12H9" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
  gear: '<circle cx="12" cy="12" r="3" stroke="currentColor" stroke-width="2" fill="none"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1" stroke="currentColor" stroke-width="2"/>',
  scan: '<path d="M4 8V5a1 1 0 011-1h3M16 4h3a1 1 0 011 1v3M20 16v3a1 1 0 01-1 1h-3M8 20H5a1 1 0 01-1-1v-3" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round"/><path d="M4 12h16" stroke="currentColor" stroke-width="2"/>',
};

export function icon(name, size = 20) {
  return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" aria-hidden="true">${ICON_PATHS[name] || ""}</svg>`;
}

export function applyTheme() {
  if (document.getElementById("theme-style")) return;
  const meta = document.querySelector('meta[name="theme-color"]') || Object.assign(document.createElement("meta"), { name: "theme-color" });
  meta.content = "#1B5E20";
  document.head.append(meta);
  document.head.append(el("style", { id: "theme-style" }, `
    :root{--g:#1B5E20;--g2:#2E7D32;--g3:#43A047;--soft:#EEF7EE;--line:#D5E7D5;--muted:#6b7a6b;--text:#1d1d1d}
    *{box-sizing:border-box}
    html,body{margin:0;font-family:"Noto Sans Bengali",system-ui,sans-serif;color:var(--text);background:#fff;-webkit-tap-highlight-color:transparent}
    button,input,textarea{font:inherit}
    @media(min-width:600px){body{background:#e6eee6;padding:24px 0}.phone{border-radius:28px;box-shadow:0 20px 60px rgba(0,0,0,.18);overflow:hidden}}
    .phone{max-width:420px;margin:0 auto;min-height:100vh;position:relative;background:#fff;display:flex;flex-direction:column;overflow:hidden}
    @media(min-width:600px){.phone{min-height:860px}}
    .hdr{background:linear-gradient(160deg,#0f5a1c,#1f8a2e);color:#fff;padding:14px 14px 58px;position:relative;display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:116px}
    .hdr h2{margin:0;font-size:18px;font-weight:700;flex:1;text-align:center}
    .hdr .ib{background:none;border:0;color:#fff;width:42px;height:42px;display:grid;place-items:center;padding:0;margin:0;cursor:pointer;border-radius:50%;position:relative}
    .hdr .ib:hover{background:rgba(255,255,255,.14)}
    .badge{position:absolute;top:4px;right:2px;min-width:18px;height:18px;border-radius:9px;background:#ff8a00;color:#fff;font-size:11px;display:grid;place-items:center;padding:0 4px}
    .wave{position:absolute;left:0;right:0;bottom:-1px;width:100%;height:46px;display:block}
    .body{padding:0 18px 112px;position:relative;z-index:1;margin-top:-36px;flex:1}
    .card{background:#fff;border:1px solid var(--line);border-radius:18px;padding:16px;margin-bottom:14px;box-shadow:0 2px 10px rgba(20,80,20,.06)}
    .btn{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;font-size:17px;font-weight:700;padding:14px;border-radius:16px;border:1.5px solid var(--g);background:var(--g);color:#fff;cursor:pointer;margin-top:12px;text-decoration:none;text-align:center}
    .btn.outline{background:#fff;color:var(--g)}
    .btn.light{background:#f3f5f3;color:#333;border-color:#e3e8e3;font-weight:600;font-size:16px}
    .btn:disabled{opacity:.55;cursor:default}
    .btn.small{width:auto;padding:8px 12px;font-size:14px;margin:0;border-radius:12px}
    .field{position:relative;margin-top:12px}
    .field>.ic{position:absolute;left:14px;top:50%;transform:translateY(-50%);color:var(--g);display:grid;pointer-events:none}
    .field input,.field textarea{width:100%;font-size:16px;padding:14px 14px 14px 46px;border:1.5px solid #cdd9cd;border-radius:14px;background:#fff;outline:none;color:var(--text)}
    .field textarea{min-height:110px;padding-top:14px;resize:vertical}
    .field input:focus,.field textarea:focus{border-color:var(--g3);box-shadow:0 0 0 3px rgba(67,160,71,.15)}
    .field .eye{position:absolute;right:8px;top:50%;transform:translateY(-50%);background:none;border:0;padding:8px;margin:0;width:auto;color:#7a8a7a;cursor:pointer}
    .field .opt{font-size:12px;color:var(--muted);position:absolute;right:14px;top:17px;pointer-events:none}
    .link{color:var(--g);font-weight:600;text-decoration:none;background:none;border:0;padding:0;cursor:pointer;font-size:15px}
    .center{text-align:center}
    .right{text-align:right}
    .divider{display:flex;align-items:center;gap:12px;color:#777;font-size:14px;margin:18px 0 4px}
    .divider::before,.divider::after{content:"";flex:1;height:1px;background:#dcdcdc}
    .pill{display:inline-block;font-size:12px;font-weight:700;padding:4px 10px;border-radius:99px;background:#e3f4e3;color:#1e7a1e;white-space:nowrap}
    .pill.warn{background:#fff3c4;color:#7a5f00}
    .pill.bad{background:#fde3e3;color:#b71c1c}
    .pill.gray{background:#eceff1;color:#455a64}
    .logo{width:64px;height:64px;border-radius:50%;background:#fff;border:1px solid var(--line);display:grid;place-items:center;overflow:hidden;flex:none}
    .logo svg{width:100%;height:100%}
    .muted{color:var(--muted);font-size:14px;line-height:1.6}
    .tiles{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:14px}
    .tile{background:var(--soft);border:0;border-radius:16px;padding:18px 8px;color:var(--g);font-weight:700;font-size:15px;display:flex;flex-direction:column;align-items:center;gap:10px;cursor:pointer;text-align:center;line-height:1.4;text-decoration:none}
    .tile .tic{width:46px;height:46px;border-radius:50%;background:#fff;display:grid;place-items:center;color:var(--g)}
    .fcard{display:flex;gap:12px;align-items:flex-start;border:1px solid var(--line);border-radius:18px;padding:14px;margin-bottom:12px;background:#fff}
    .fcard .meta{flex:1;min-width:0}
    .fcard .name{font-weight:700;color:var(--text);font-size:16px;margin-bottom:2px}
    .fcard .ln{font-size:14px;color:var(--muted);line-height:1.6}
    .fcard .go{margin-top:10px;display:flex;justify-content:flex-end}
    .info{display:flex;gap:12px;align-items:center;padding:12px 0;font-size:16px;border-bottom:1px solid #eef3ee}
    .info:last-child{border-bottom:0}
    .info .ic{color:var(--g);display:grid;flex:none}
    .okbox{display:flex;gap:10px;align-items:flex-start;background:#e6f4e6;border-radius:14px;padding:14px;margin-top:14px;font-size:15px;line-height:1.6}
    .okbox .ic{color:var(--g);flex:none;margin-top:2px}
    .notice{background:#fff8e1;border:1px solid #f0d98a;border-radius:14px;padding:12px;font-size:15px;line-height:1.6;margin-top:12px}
    .notice.bad{background:#fdecea;border-color:#f5b5ad}
    .bottom{position:absolute;left:0;right:0;bottom:0;background:#fff;border-top:1px solid var(--line);display:flex;justify-content:space-around;align-items:flex-end;padding:8px 14px calc(10px + env(safe-area-inset-bottom,0px));z-index:5}
    .bottom .nb{background:none;border:0;padding:4px 6px;margin:0;width:auto;color:#6b7a6b;font-size:12px;display:flex;flex-direction:column;align-items:center;gap:2px;cursor:pointer;text-decoration:none}
    .nico{width:26px;height:26px;object-fit:contain;display:block}
    .bottom .nb.on{color:var(--g);font-weight:700}
    .bottom .plus{width:56px;height:56px;border-radius:50%;background:var(--g);color:#fff;display:grid;place-items:center;margin-top:-28px;box-shadow:0 8px 18px rgba(27,94,32,.35);text-decoration:none;border:0;cursor:pointer;padding:0}
    .sheet-bg{position:fixed;inset:0;background:rgba(0,0,0,.42);display:flex;align-items:flex-end;justify-content:center;z-index:30}
    .sheet{background:#fff;width:100%;max-width:420px;border-radius:22px 22px 0 0;padding:18px 18px 26px;max-height:80vh;overflow:auto}
    .sheet h3{margin:0 0 12px;color:var(--g);font-size:17px}
    .sheet .row{padding:12px 0;border-bottom:1px solid #eef3ee;font-size:15px}
    .sheet .row:last-child{border-bottom:0}
    .toast{position:fixed;left:50%;bottom:90px;transform:translateX(-50%) translateY(20px);background:#263238;color:#fff;padding:12px 18px;border-radius:12px;opacity:0;transition:.25s;max-width:90%;z-index:40;font-size:15px;pointer-events:none}
    .toast.show{opacity:1;transform:translateX(-50%) translateY(0)}
    .hidden{display:none!important}
    .stage{position:relative;width:100%;aspect-ratio:1024/1536;container-type:inline-size;overflow:hidden;background:#fff}
    .shot{position:absolute;inset:0;width:100%;height:100%;display:block;user-select:none;-webkit-user-drag:none}
    .hot{position:absolute;z-index:3;background:transparent;border:0;padding:0;margin:0;cursor:pointer;border-radius:30px}
    .cov{position:absolute;z-index:2;background:#fff;display:flex;align-items:center;justify-content:center;text-align:center;overflow:hidden;line-height:1.35;color:#111;pointer-events:none;box-sizing:border-box;padding:0 2cqw}
    .cov.live{pointer-events:auto;align-items:flex-start;justify-content:flex-start;text-align:left;overflow:auto}
    .fld{position:absolute;z-index:3;border:0;background:#fff;outline:none;color:#222;box-sizing:border-box;padding:0 1.5cqw;border-radius:0;min-width:0}
    .fld::placeholder{color:#7b7b7b}
    textarea.fld{resize:none;padding-top:2cqw;font-family:inherit}
    .debug .hot{outline:2px solid red;background:rgba(255,0,0,.15)}
    .debug .fld{outline:2px dashed blue}

    .corner{position:absolute;top:0;left:0;width:230px;height:190px;pointer-events:none;z-index:0}
    .trees{position:absolute;left:0;right:0;bottom:0;width:100%;pointer-events:none;z-index:0}
    .ringed{position:absolute;inset:0;pointer-events:none}
    .scan{width:100%;border-radius:16px;margin-top:10px;background:#000}
    .hero{display:flex;justify-content:center;margin:18px 0 4px}
    .hero svg{width:100%;max-width:300px;height:auto}
  `));
}

// Bottom-sheet with a title and content nodes. Returns a close function.
export function bottomNavHTML(active) {
  const item = (key, href, img, label) => `<a class="nb${active === key ? " on" : ""}" href="${href}"><img class="nico" src="${img}" alt="">${label}</a>`;
  return `<nav class="bottom">
    ${item("home", "index.html", "images/asset-nav-home.png", "হোম")}
    ${item("cal", "calendar.html", "images/asset-nav-cal.png", "ক্যালেন্ডার")}
    <a class="plus" href="create.html" aria-label="নতুন ফাউন্ডেশন">${icon("plus", 26)}</a>
    ${item("msg", "messages.html", "images/asset-nav-mail.png", "বার্তা")}
    <a class="nb${active === "set" ? " on" : ""}" href="settings.html">${icon("user", 22)}প্রোফাইল</a>
  </nav>`;
}

// Turn an HTML string (icons, logo) into a DOM node.
export function markup(html) {
  const w = document.createElement("span");
  w.innerHTML = html;
  return w;
}
export function logoEl() {
  const d = document.createElement("div");
  d.className = "logo";
  d.innerHTML = LOGO_SVG;
  return d;
}

export function openSheet(title, nodes = [], { onClose = null } = {}) {
  applyTheme();
  const close = () => { bg.remove(); if (onClose) onClose(); };
  const bg = el("div", { class: "sheet-bg", onclick: (e) => { if (e.target === bg) close(); } },
    el("div", { class: "sheet" }, el("h3", {}, title), ...nodes));
  document.body.append(bg);
  return close;
}

// Header with wave bottom. back: optional click handler for the back arrow.
export function headerHTML(title, { back = null, right = "" } = {}) {
  return `<header class="hdr">
    ${back ? `<button class="ib" id="hdr-back" aria-label="পিছনে">${icon("back", 22)}</button>` : `<span style="width:42px"></span>`}
    <h2>${title}</h2>
    ${right || `<span style="width:42px"></span>`}
    ${WAVE_TOP.replace('class="wave"', 'class="wave"')}
  </header>`;
}

// Green swoosh in the top-left corner (as in the design) and the tree band at the bottom.
export const CORNER_SVG = `<svg class="corner" viewBox="0 0 260 220" preserveAspectRatio="none" aria-hidden="true">
  <path d="M0 0H260Q150 30 0 120Z" fill="#1f8a2e"/>
  <path d="M0 0H170Q90 30 0 96Z" fill="#43A047" opacity=".75"/>
  <path d="M0 40Q90 110 0 210Z" fill="#c8e6c9" opacity=".8"/>
</svg>`;

// ================= Design-screen stage: the design image is the page; buttons and fields sit on top =================
// Coordinates are in the design image's own pixels (1024 x 1536).
// Design size in pixels. Most screens are 1024 x 1536; a page can change it with setDesignSize().
let DW = 1024, DH = 1536;
export function setDesignSize(w, h) { DW = w; DH = h; }
const PCT_X = (x) => (x / DW * 100).toFixed(3) + "%";
const PCT_Y = (y) => (y / DH * 100).toFixed(3) + "%";
const POS = (x, y, w, h) => `left:${PCT_X(x)};top:${PCT_Y(y)};width:${(w / DW * 100).toFixed(3)}%;height:${(h / DH * 100).toFixed(3)}%`;
export const TXT = (px) => (px / (DW / 100)).toFixed(3) + "cqw";   // font size relative to the design width

export function stage(src, inner) {
  return `<div class="stage" style="aspect-ratio:${DW}/${DH}"><img class="shot" src="${src}" alt="">${inner}</div>`;
}
// Invisible clickable area over a part of the design.
export function hot(x, y, w, h, act, extra = "") {
  return `<button type="button" class="hot" data-act="${act}" style="${POS(x, y, w, h)}" ${extra}></button>`;
}
// Covers part of the design with live text (used where the design shows sample text).
export function cover(x, y, w, h, inner = "", style = "", pass = false) {
  return `<div class="cov${pass ? " live" : ""}" style="${POS(x, y, w, h)};${style}">${inner}</div>`;
}
// White input placed over a design field; the placeholder matches the design text.
export function field(x, y, w, h, { id = "", type = "text", ph = "", fs = 30, extra = "" } = {}) {
  return `<input class="fld" id="${id}" type="${type}" placeholder="${ph}" style="${POS(x, y, w, h)};font-size:${TXT(fs)}" ${extra}>`;
}
export function bindActs(root, acts) {
  root.querySelectorAll("[data-act]").forEach((b) => {
    const f = acts[b.dataset.act];
    if (f) b.addEventListener("click", f);
  });
}
export const escHTML = (v) => String(v ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

// Dashboard totals (public) and reviewer-only counts. Written by Cloud Functions.
export async function getSummary(fid) {
  const pub = await getDoc(doc(db, "foundations", fid, "public", "summary"));
  let adm = null;
  try {
    const a = await getDoc(doc(db, "foundations", fid, "admin", "summary"));
    adm = a.exists() ? a.data() : null;
  } catch (e) { adm = null; }   // members without review rights are denied here, which is intended
  return { pub: pub.exists() ? pub.data() : null, adm };
}

export const refreshSummary = (fid) => callFn("refreshSummary", { fid });
