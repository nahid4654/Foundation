// Foundation Management App: server-side functions.
// Deploy: cd functions && npm install && firebase deploy --only functions
// Email OTP needs the Firebase "Trigger Email" extension watching the `mail` collection.
const crypto = require('crypto');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue, Timestamp } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { getMessaging } = require('firebase-admin/messaging');
const { getStorage } = require('firebase-admin/storage');

initializeApp();
const db = getFirestore();

const OTP_TTL_MS = 10 * 60 * 1000;      // code valid 10 minutes
const VERIFIED_MS = 5 * 60 * 1000;      // after a correct code, sensitive action allowed for 5 minutes
const MAX_ATTEMPTS = 5;
const COOLDOWN_MS = 60 * 1000;
const ID_PATTERN = /^[A-Z]{3}-[0-9]{6}$/;

// ---------- Push on new inbox entry ----------
exports.pushNotification = onDocumentCreated('users/{uid}/notifications/{nid}', async (event) => {
  const data = event.data.data();
  const uid = event.params.uid;
  const user = await db.collection('users').doc(uid).get();
  const tokens = (user.data() && user.data().fcmTokens) || [];
  if (tokens.length === 0) return;
  const res = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title: data.title || 'ফাউন্ডেশন', body: data.body || '' },
    data: { fid: data.fid || '', type: data.type || '' },
  });
  const dead = [];
  res.responses.forEach((r, i) => {
    if (!r.success && r.error && ['messaging/registration-token-not-registered',
      'messaging/invalid-registration-token'].includes(r.error.code)) dead.push(tokens[i]);
  });
  if (dead.length) {
    await db.collection('users').doc(uid).update({ fcmTokens: FieldValue.arrayRemove(...dead) });
  }
});

// ---------- Helpers ----------
async function requirePresident(uid, fid) {
  const m = await db.collection('foundations').doc(fid).collection('members').doc(uid).get();
  if (!m.exists || m.data().role !== 'president' || m.data().status === 'removed') {
    throw new HttpsError('permission-denied', 'শুধু সভাপতি এই কাজ করতে পারবেন।');
  }
}

function hashCode(code, uid, fid) {
  return crypto.createHash('sha256').update(`${fid}|${uid}|${code}`).digest('hex');
}

// ---------- OTP: request a code by email ----------
exports.requestSensitiveOtp = onCall(async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'প্রথমে লগইন করুন।');
  const fid = String(req.data.fid || '');
  await requirePresident(uid, fid);

  const ref = db.collection('foundations').doc(fid).collection('otpChallenges').doc(uid);
  const prev = await ref.get();
  if (prev.exists && prev.data().sentAt) {
    const since = Date.now() - prev.data().sentAt.toMillis();
    if (since < COOLDOWN_MS) throw new HttpsError('resource-exhausted', 'এক মিনিট পরে আবার কোড চান।');
  }

  const code = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
  const email = (await getAuth().getUser(uid)).email;
  if (!email) throw new HttpsError('failed-precondition', 'এই অ্যাকাউন্টে ইমেইল নেই।');

  await ref.set({
    hash: hashCode(code, uid, fid),
    expiresAt: Timestamp.fromMillis(Date.now() + OTP_TTL_MS),
    attempts: 0,
    sentAt: Timestamp.now(),
    verifiedUntil: null,
  });
  await db.collection('mail').add({
    to: email,
    message: {
      subject: 'ফাউন্ডেশন ম্যানেজমেন্ট: নিরাপত্তা কোড',
      text: `আপনার নিরাপত্তা কোড: ${code}\nএটি ১০ মিনিট বৈধ। কেউ চাইলে এই কোড দেবেন না।`,
    },
  });
  return { ok: true };
});

// ---------- OTP: verify a code; marks the person as verified for a short window ----------
exports.verifySensitiveOtp = onCall(async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'প্রথমে লগইন করুন।');
  const fid = String(req.data.fid || '');
  const code = String(req.data.code || '');
  await requirePresident(uid, fid);

  const ref = db.collection('foundations').doc(fid).collection('otpChallenges').doc(uid);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError('not-found', 'আগে কোড পাঠান।');
  const d = snap.data();
  if (!d.hash) throw new HttpsError('failed-precondition', 'আগে নতুন কোড নিন।');
  if (d.expiresAt.toMillis() < Date.now()) throw new HttpsError('deadline-exceeded', 'কোডের মেয়াদ শেষ। নতুন কোড নিন।');
  if (d.attempts >= MAX_ATTEMPTS) throw new HttpsError('resource-exhausted', 'অনেকবার ভুল হয়েছে। নতুন কোড নিন।');

  const ok = crypto.timingSafeEqual(Buffer.from(hashCode(code, uid, fid)), Buffer.from(d.hash));
  if (!ok) {
    await ref.update({ attempts: FieldValue.increment(1) });
    throw new HttpsError('invalid-argument', 'কোড ভুল।');
  }
  await ref.set({
    hash: null,
    attempts: 0,
    verifiedUntil: Timestamp.fromMillis(Date.now() + VERIFIED_MS),
  }, { merge: true });
  return { ok: true };
});

// ---------- Foundation ID change (President, OTP-verified, one time) ----------
async function copyTree(src, dst) {
  const data = (await src.get()).data();
  if (data) await dst.set(data);
  for (const sub of await src.listCollections()) {
    for (const doc of (await sub.get()).docs) {
      await copyTree(doc.ref, dst.collection(sub.id).doc(doc.id));
    }
  }
}

exports.changeFoundationId = onCall({ timeoutSeconds: 540, memory: '512MiB' }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'প্রথমে লগইন করুন।');
  const oldId = String(req.data.fid || '');
  const newId = String(req.data.newId || '').trim().toUpperCase();
  await requirePresident(uid, oldId);
  if (!ID_PATTERN.test(newId)) {
    throw new HttpsError('invalid-argument', 'ID-এর ফরম্যাট হবে FND-204851 এর মতো।');
  }

  // Must have a fresh OTP verification, which is used up here.
  const otpRef = db.collection('foundations').doc(oldId).collection('otpChallenges').doc(uid);
  const otp = await otpRef.get();
  if (!otp.exists || !otp.data().verifiedUntil || otp.data().verifiedUntil.toMillis() < Date.now()) {
    throw new HttpsError('permission-denied', 'প্রথমে নিরাপত্তা কোড যাচাই করুন।');
  }
  await otpRef.update({ verifiedUntil: null });

  const idxRef = db.collection('foundationIdIndex').doc(newId);
  await db.runTransaction(async (tx) => {
    const idx = await tx.get(idxRef);
    if (idx.exists) throw new HttpsError('already-exists', 'এই ID আগে থেকেই ব্যবহৃত।');
    tx.set(idxRef, { createdBy: uid, previousId: oldId });
  });

  const oldRef = db.collection('foundations').doc(oldId);
  const newRef = db.collection('foundations').doc(newId);
  await copyTree(oldRef, newRef);

  // Move each member's list entry to the new ID.
  const members = await newRef.collection('members').get();
  for (const m of members.docs) {
    const old = db.collection('users').doc(m.id).collection('memberships').doc(oldId);
    const snap = await old.get();
    if (snap.exists) {
      await db.collection('users').doc(m.id).collection('memberships').doc(newId).set(snap.data());
      await old.delete();
    }
  }

  // Old record stays for history, but is frozen and points to the new ID.
  await oldRef.update({ status: 'moved', movedTo: newId, movedAt: FieldValue.serverTimestamp() });
  await newRef.collection('auditLogs').add({
    byUid: uid, action: 'foundation.id.change', targetUid: '',
    before: { fid: oldId }, after: { fid: newId }, at: FieldValue.serverTimestamp(),
  });
  return { ok: true, newId };
});

// =====================================================================
// Server-side notifications (replaces client fan-out) and chat auto-delete.
// =====================================================================
const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { Timestamp: Ts } = require('firebase-admin/firestore');

async function activeMembers(fid, roleFilter) {
  const snap = await db.collection('foundations').doc(fid).collection('members').get();
  return snap.docs
    .filter((d) => d.data().status === 'active' && (!roleFilter || d.data().role === roleFilter))
    .map((d) => d.id);
}

async function inbox(fid, uids, payload) {
  for (let i = 0; i < uids.length; i += 400) {
    const batch = db.batch();
    for (const u of uids.slice(i, i + 400)) {
      batch.set(db.collection('users').doc(u).collection('notifications').doc(), {
        fid, sender: 'system', read: false, createdAt: FieldValue.serverTimestamp(), ...payload,
      });
    }
    await batch.commit();
  }
}

const whenText = (ts) => (ts && ts.toMillis
  ? new Date(ts.toMillis()).toLocaleString('bn-BD', { timeZone: 'Asia/Dhaka', dateStyle: 'medium', timeStyle: 'short' })
  : '');

exports.onNoticeCreated = onDocumentCreated('foundations/{fid}/notices/{nid}', async (e) => {
  const n = e.data.data();
  const role = n.audience && n.audience !== 'all' ? n.audience : null;
  await inbox(e.params.fid, await activeMembers(e.params.fid, role),
    { type: 'notice', title: 'নতুন নোটিশ: ' + (n.title || ''), body: n.category || '' });
});

exports.onMeetingCreated = onDocumentCreated('foundations/{fid}/meetings/{mid}', async (e) => {
  const m = e.data.data();
  await inbox(e.params.fid, await activeMembers(e.params.fid),
    { type: 'meeting', title: 'নতুন মিটিং: ' + (m.title || ''), body: whenText(m.date) });
});

exports.onVoteCreated = onDocumentCreated('foundations/{fid}/votes/{vid}', async (e) => {
  const v = e.data.data();
  await inbox(e.params.fid, await activeMembers(e.params.fid), { type: 'vote', title: 'নতুন ভোট', body: v.question || '' });
});

exports.onVoteResultsPublished = onDocumentUpdated('foundations/{fid}/votes/{vid}', async (e) => {
  const before = e.data.before.data(), after = e.data.after.data();
  if (after.resultsPublished && !before.resultsPublished) {
    await inbox(e.params.fid, await activeMembers(e.params.fid),
      { type: 'vote', title: 'ভোটের ফলাফল প্রকাশিত', body: after.question || '' });
  }
});

exports.onDepositCreated = onDocumentCreated('foundations/{fid}/deposits/{depId}', async (e) => {
  const d = e.data.data();
  if (d.status !== 'approved') return;
  await inbox(e.params.fid, [d.memberUid],
    { type: 'deposit', title: 'জমা রেকর্ড করা হয়েছে', body: `${d.amount} টাকা (${d.method || ''})` });
});

exports.onMemberChanged = onDocumentUpdated('foundations/{fid}/members/{uid}', async (e) => {
  const before = e.data.before.data(), after = e.data.after.data();
  const uid = e.params.uid;
  if (before.role !== after.role) {
    await inbox(e.params.fid, [uid], { type: 'role', title: 'আপনার পদ বদলানো হয়েছে', body: 'নতুন পদ: ' + after.role });
  }
  if (before.status !== 'active' && after.status === 'active') {
    await inbox(e.params.fid, [uid], { type: 'membership', title: 'সদস্যপদ সক্রিয় হয়েছে', body: 'আপনার সদস্যপদ এখন পূর্ণভাবে সক্রিয়।' });
  }
});

exports.onApplicationChanged = onDocumentUpdated('foundations/{fid}/applications/{uid}', async (e) => {
  const before = e.data.before.data(), after = e.data.after.data();
  if (before.status === after.status) return;
  if (after.status === 'approved') {
    await inbox(e.params.fid, [e.params.uid], { type: 'membership', title: 'সদস্য আবেদন অনুমোদিত',
      body: 'সদস্যপদ সক্রিয় করতে ১০০ টাকা জমা দিন।' });
  } else if (after.status === 'rejected') {
    await inbox(e.params.fid, [e.params.uid], { type: 'membership', title: 'সদস্য আবেদন প্রত্যাখ্যাত',
      body: 'দুঃখিত, আপনার সদস্য আবেদন এই মুহূর্তে অনুমোদিত হয়নি।' });
  }
});

// Chat auto-delete: runs daily for foundations that set autoDeleteDays > 0.
exports.purgeOldChat = onSchedule('every 24 hours', async () => {
  const foundations = await db.collection('foundations').where('autoDeleteDays', '>', 0).get();
  for (const f of foundations.docs) {
    const days = Number(f.data().autoDeleteDays) || 0;
    if (days <= 0) continue;
    const cutoff = Ts.fromMillis(Date.now() - days * 24 * 60 * 60 * 1000);
    for (;;) {
      const old = await db.collection('foundations').doc(f.id).collection('messages')
        .where('createdAt', '<', cutoff).limit(400).get();
      if (old.empty) break;
      const batch = db.batch();
      old.docs.forEach((d) => batch.delete(d.ref));
      await batch.commit();
    }
  }
});

// ---------- Expense bill link (members with expense or report access only) ----------
exports.getExpenseBillUrl = onCall(async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'প্রথমে লগইন করুন।');
  const fid = String(req.data.fid || '');
  const path = String(req.data.path || '');
  if (!path.startsWith(`foundations/${fid}/expenses/`) || path.includes('..')) {
    throw new HttpsError('invalid-argument', 'ফাইল পাওয়া যায়নি।');
  }
  const m = await db.collection('foundations').doc(fid).collection('members').doc(uid).get();
  const d = m.exists ? m.data() : null;
  const allowed = d && d.status === 'active' &&
    (d.role === 'president' || (d.permissions && (d.permissions['reports.view'] || d.permissions['expenses.create'])));
  if (!allowed) throw new HttpsError('permission-denied', 'এই বিল দেখার অনুমতি নেই।');
  const [url] = await getStorage().bucket().file(path).getSignedUrl({
    action: 'read', expires: Date.now() + 10 * 60 * 1000,
  });
  return { url };
});
