import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const projectId = 'demo-foundation-manager';
const foundationId = 'FND-204851';
let testEnv;

before(async () => {
  const rules = await readFile(new URL('../firestore.rules', import.meta.url), 'utf8');
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });
});

after(async () => {
  await testEnv?.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const firestore = context.firestore();
    await setDoc(doc(firestore, 'foundations', foundationId), {
      ownerUid: 'president',
      name: 'নূরী ফাউন্ডেশন',
      memberCount: 4,
      totalDeposits: 1000,
      totalExpenses: 200,
      totalBalance: 800,
      settings: { pollsEnabled: true, groupChatEnabled: true, notificationsEnabled: true },
    });

    const members = [
      ['president', 'president', { manageMembers: true, manageFinance: true, manageNotices: true, viewAuditLogs: true }],
      ['member-a', 'member', {}],
      ['member-b', 'member', {}],
      ['cashier', 'cashier', {}],
      ['admin', 'admin', { manageMembers: true }],
      ['finance-admin', 'admin', { manageFinance: true }],
    ];
    for (const [uid, role, permissions] of members) {
      await setDoc(doc(firestore, 'foundations', foundationId, 'members', uid), {
        uid,
        displayName: uid,
        role,
        additionalRoles: [],
        status: 'active',
        depositedTotal: 100,
        permissions,
      });
      await setDoc(doc(firestore, 'foundations', foundationId, 'memberFinances', uid), {
        uid,
        depositedTotal: 100,
        status: 'active',
      });
      await setDoc(doc(firestore, 'foundations', foundationId, 'memberDirectory', uid), {
        uid,
        displayName: uid,
        role,
        additionalRoles: [],
        status: 'active',
      });
      await setDoc(doc(firestore, 'users', uid, 'memberships', foundationId), {
        foundationId,
        role,
        additionalRoles: [],
        status: 'active',
      });
    }

    await setDoc(doc(firestore, 'foundations', foundationId, 'deposits', 'deposit-a'), {
      memberUid: 'member-a', amount: 100, createdBy: 'cashier', status: 'active',
    });
    await setDoc(doc(firestore, 'foundations', foundationId, 'deposits', 'deposit-b'), {
      memberUid: 'member-b', amount: 100, createdBy: 'cashier', status: 'active',
    });
    await setDoc(doc(firestore, 'foundations', foundationId, 'polls', 'secret-poll'), {
      question: 'প্রস্তাবটি গ্রহণ করবেন?',
      options: ['হ্যাঁ', 'না'],
      createdBy: 'president',
      secret: true,
      status: 'open',
      endAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
      resultsPublished: false,
    });
    await setDoc(doc(firestore, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'anonymous-token'), {
      option: 'হ্যাঁ',
      createdAt: new Date(),
    });
    await setDoc(doc(firestore, 'foundations', foundationId, 'polls', 'secret-poll', 'receipts', 'member-a'), {
      uid: 'member-a', ballotId: 'anonymous-token', createdAt: new Date(),
    });
    await setDoc(doc(firestore, 'foundations', foundationId, 'polls', 'public-poll'), {
      question: 'সাধারণ সভার তারিখ কোনটি হবে?',
      options: ['শুক্রবার', 'শনিবার'],
      createdBy: 'president',
      secret: false,
      status: 'open',
      endAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
      resultsPublished: false,
    });
    await setDoc(doc(firestore, 'foundations', foundationId, 'polls', 'public-poll', 'ballots', 'public-ballot'), {
      option: 'শুক্রবার',
      createdAt: new Date(),
    });
  });
});

function asUser(uid) {
  return testEnv.authenticatedContext(uid).firestore();
}

function memberPath(firestore, uid) {
  return doc(firestore, 'foundations', foundationId, 'members', uid);
}

function depositPath(firestore, id) {
  return doc(firestore, 'foundations', foundationId, 'deposits', id);
}


test('new foundation owner can create the first private finance summary atomically', async () => {
  const founder = asUser('new-founder');
  const batch = writeBatch(founder);
  const foundationRef = doc(founder, 'foundations', 'NEW-100001');
  const memberRef = doc(founder, 'foundations', 'NEW-100001', 'members', 'new-founder');
  const financeRef = doc(founder, 'foundations', 'NEW-100001', 'memberFinances', 'new-founder');
  const directoryRef = doc(founder, 'foundations', 'NEW-100001', 'memberDirectory', 'new-founder');
  const membershipRef = doc(founder, 'users', 'new-founder', 'memberships', 'NEW-100001');
  batch.set(foundationRef, { ownerUid: 'new-founder', name: 'নতুন ফাউন্ডেশন', memberCount: 1, totalDeposits: 0, totalExpenses: 0, totalBalance: 0, settings: { pollsEnabled: true } });
  batch.set(memberRef, { uid: 'new-founder', displayName: 'Founder', role: 'president', additionalRoles: [], status: 'active', depositedTotal: 0, permissions: { manageMembers: true, manageFinance: true } });
  batch.set(financeRef, { uid: 'new-founder', depositedTotal: 0, status: 'active' });
  batch.set(directoryRef, { uid: 'new-founder', displayName: 'Founder', role: 'president', additionalRoles: [], status: 'active' });
  batch.set(membershipRef, { foundationId: 'NEW-100001', role: 'president', additionalRoles: [], status: 'active' });
  await assertSucceeds(batch.commit());
});

test('members can read only their own individual deposit rows', async () => {
  const memberA = asUser('member-a');
  await assertSucceeds(getDoc(depositPath(memberA, 'deposit-a')));
  await assertFails(getDoc(depositPath(memberA, 'deposit-b')));
  await assertSucceeds(getDoc(depositPath(asUser('president'), 'deposit-b')));
  await assertSucceeds(getDoc(depositPath(asUser('cashier'), 'deposit-b')));
});

test('finance-only admins can read financial summaries but not private member profiles', async () => {
  const financeAdmin = asUser('finance-admin');
  const ownSummary = doc(financeAdmin, 'foundations', foundationId, 'memberFinances', 'member-a');
  const privateProfile = memberPath(financeAdmin, 'member-a');
  await assertSucceeds(getDoc(ownSummary));
  await assertFails(getDoc(privateProfile));
  await assertFails(getDoc(memberPath(asUser('cashier'), 'member-a')));
  await assertSucceeds(getDoc(doc(asUser('cashier'), 'foundations', foundationId, 'memberFinances', 'member-a')));
  await assertSucceeds(getDoc(doc(asUser('member-a'), 'foundations', foundationId, 'memberFinances', 'member-a')));
  await assertFails(getDoc(doc(asUser('member-a'), 'foundations', foundationId, 'memberFinances', 'member-b')));
});


test('President can migrate an exact legacy finance summary but cannot invent a different total', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await context.firestore().collection('foundations').doc(foundationId)
      .collection('memberFinances').doc('member-a').delete();
  });
  const president = asUser('president');
  const summaryRef = doc(president, 'foundations', foundationId, 'memberFinances', 'member-a');
  await assertSucceeds(setDoc(summaryRef, {
    uid: 'member-a', depositedTotal: 100, status: 'active', migratedAt: new Date(),
  }));

  await testEnv.withSecurityRulesDisabled(async (context) => {
    await context.firestore().collection('foundations').doc(foundationId)
      .collection('memberFinances').doc('member-b').delete();
  });
  await assertFails(setDoc(doc(president, 'foundations', foundationId, 'memberFinances', 'member-b'), {
    uid: 'member-b', depositedTotal: 999999, status: 'active', migratedAt: new Date(),
  }));
});

test('ordinary members cannot change aggregate balances or create expenses', async () => {
  const member = asUser('member-a');
  await assertFails(updateDoc(doc(member, 'foundations', foundationId), {
    totalDeposits: 999999,
    totalBalance: 999799,
  }));
  await assertFails(setDoc(doc(member, 'foundations', foundationId, 'expenses', 'illegal'), {
    title: 'অবৈধ খরচ', amount: 500, createdBy: 'member-a', status: 'active',
  }));
});


test('delegated member managers must approve an application with all membership records atomically', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'foundations', foundationId, 'applications', 'new-applicant'), {
      uid: 'new-applicant', name: 'নতুন সদস্য', status: 'pending',
    });
  });
  const admin = asUser('admin');
  const application = doc(admin, 'foundations', foundationId, 'applications', 'new-applicant');
  await assertFails(updateDoc(application, { status: 'anything' }));
  await assertFails(updateDoc(application, { status: 'approved', approvedBy: 'admin', approvedAt: new Date() }));
  await assertFails(updateDoc(application, { status: 'declined', reviewedBy: 'admin', reviewedAt: new Date() }));

  const batch = writeBatch(admin);
  batch.update(application, { status: 'approved', approvedBy: 'admin', approvedAt: new Date() });
  batch.set(doc(admin, 'foundations', foundationId, 'members', 'new-applicant'), {
    uid: 'new-applicant', displayName: 'নতুন সদস্য', role: 'member', additionalRoles: [],
    status: 'pending_payment', depositedTotal: 0, permissions: {},
  });
  batch.set(doc(admin, 'foundations', foundationId, 'memberFinances', 'new-applicant'), {
    uid: 'new-applicant', depositedTotal: 0, status: 'pending_payment',
  });
  batch.set(doc(admin, 'foundations', foundationId, 'memberDirectory', 'new-applicant'), {
    uid: 'new-applicant', displayName: 'নতুন সদস্য', role: 'member', additionalRoles: [], status: 'pending_payment',
  });
  batch.set(doc(admin, 'users', 'new-applicant', 'memberships', foundationId), {
    foundationId, role: 'member', additionalRoles: [], status: 'pending_payment',
  });
  batch.update(doc(admin, 'foundations', foundationId), {
    memberCount: 5, lastMemberChangeUid: 'new-applicant',
    lastMemberChangeType: 'application_approved',
  });
  await assertSucceeds(batch.commit());
});


test('members must request profile changes and a delegated member manager approves them atomically', async () => {
  const member = asUser('member-a');
  const requestRef = doc(collection(member, 'foundations', foundationId, 'profileChangeRequests'), 'phone-change');
  await assertSucceeds(setDoc(requestRef, {
    uid: 'member-a', displayName: 'member-a', changes: { phone: '01700000000' }, status: 'pending', createdAt: new Date(),
  }));
  await assertFails(updateDoc(memberPath(member, 'member-a'), { phone: '01899999999' }));
  await assertFails(updateDoc(memberPath(member, 'member-a'), { role: 'president' }));

  const admin = asUser('admin');
  const memberRef = memberPath(admin, 'member-a');
  const adminRequestRef = doc(admin, 'foundations', foundationId, 'profileChangeRequests', 'phone-change');
  const batch = writeBatch(admin);
  batch.update(memberRef, { phone: '01700000000', lastProfileChangeRequestId: 'phone-change', updatedAt: new Date() });
  batch.update(adminRequestRef, { status: 'approved', reviewedBy: 'admin', reviewedAt: new Date() });
  batch.set(doc(admin, 'foundations', foundationId, 'auditLogs', 'profile-change-log'), {
    action: 'profile_change_approved', message: 'প্রোফাইল তথ্য পরিবর্তন', actorUid: 'admin', targetUid: 'member-a', createdAt: new Date(),
  });
  await assertSucceeds(batch.commit());
  await assertFails(updateDoc(adminRequestRef, { status: 'rejected', reviewedBy: 'admin', reviewedAt: new Date() }));
});

test('President cannot freely change the member count; status changes must update all mirrors', async () => {
  const president = asUser('president');
  const foundationRef = doc(president, 'foundations', foundationId);
  await assertFails(updateDoc(foundationRef, { memberCount: 999 }));

  const batch = writeBatch(president);
  batch.update(memberPath(president, 'member-a'), {
    status: 'suspended', statusReason: 'পরীক্ষা', statusChangedBy: 'president', statusChangedAt: new Date(), updatedAt: new Date(),
  });
  batch.update(doc(president, 'foundations', foundationId, 'memberDirectory', 'member-a'), { status: 'suspended', updatedAt: new Date() });
  batch.update(doc(president, 'users', 'member-a', 'memberships', foundationId), { status: 'suspended', updatedAt: new Date() });
  batch.update(doc(president, 'foundations', foundationId, 'memberFinances', 'member-a'), { status: 'suspended', updatedAt: new Date() });
  batch.update(foundationRef, { memberCount: 3, lastMemberChangeUid: 'member-a', lastMemberChangeType: 'status_changed', updatedAt: new Date() });
  batch.set(doc(president, 'foundations', foundationId, 'auditLogs', 'member-status-log'), {
    action: 'member_status_changed', message: 'সদস্য সাময়িক নিষ্ক্রিয়', actorUid: 'president', targetUid: 'member-a',
  });
  await assertSucceeds(batch.commit());
});

test('cashier can create an expense, but cannot create or edit projects', async () => {
  const cashier = asUser('cashier');
  await assertSucceeds(setDoc(doc(cashier, 'foundations', foundationId, 'expenses', 'cashier-expense'), {
    title: 'অফিস খরচ', amount: 50, createdBy: 'cashier', status: 'active',
  }));
  await assertFails(setDoc(doc(cashier, 'foundations', foundationId, 'projects', 'cashier-project'), {
    name: 'অননুমোদিত প্রকল্প', status: 'active', createdBy: 'cashier',
  }));
});

test('only the President can assign roles and all role mirrors must change atomically', async () => {
  const president = asUser('president');

  // A role change in only the private member document must be rejected.
  await assertFails(updateDoc(memberPath(president, 'member-a'), {
    role: 'cashier',
    additionalRoles: [],
    permissions: { manageMembers: false, manageFinance: false, manageNotices: false, viewAuditLogs: false },
  }));

  // President, directory and user-membership mirrors must stay in sync.
  const batch = writeBatch(president);
  batch.update(memberPath(president, 'member-a'), {
    role: 'cashier',
    additionalRoles: [],
    permissions: { manageMembers: false, manageFinance: true, manageNotices: false, viewAuditLogs: false },
  });
  batch.update(doc(president, 'foundations', foundationId, 'memberDirectory', 'member-a'), {
    role: 'cashier', additionalRoles: [],
  });
  batch.update(doc(president, 'users', 'member-a', 'memberships', foundationId), {
    role: 'cashier', additionalRoles: [],
  });
  await assertSucceeds(batch.commit());

  await assertFails(updateDoc(memberPath(president, 'member-b'), {
    role: 'president',
    additionalRoles: [],
    permissions: {},
  }));
  await assertFails(updateDoc(memberPath(asUser('admin'), 'member-b'), {
    role: 'cashier',
    additionalRoles: [],
    permissions: {},
  }));
});

test('secret ballots hide voter identity and are visible to President only after closure', async () => {
  const president = asUser('president');
  const memberA = asUser('member-a');
  const memberB = asUser('member-b');
  const ballotA = doc(president, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'anonymous-token');
  const receiptA = doc(memberA, 'foundations', foundationId, 'polls', 'secret-poll', 'receipts', 'member-a');

  await assertSucceeds(getDoc(receiptA));
  await assertFails(getDoc(doc(memberB, 'foundations', foundationId, 'polls', 'secret-poll', 'receipts', 'member-a')));
  await assertFails(getDoc(doc(memberA, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'anonymous-token')));
  await assertFails(getDoc(ballotA));

  await assertSucceeds(updateDoc(doc(president, 'foundations', foundationId, 'polls', 'secret-poll'), {
    status: 'closed',
    closedAt: new Date(),
  }));
  await assertSucceeds(getDoc(ballotA));
  await assertFails(getDoc(doc(memberA, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'anonymous-token')));
});


test('public poll results stay hidden until the President closes and publishes them', async () => {
  const member = asUser('member-a');
  const president = asUser('president');
  const memberBallot = doc(member, 'foundations', foundationId, 'polls', 'public-poll', 'ballots', 'public-ballot');
  const presidentBallot = doc(president, 'foundations', foundationId, 'polls', 'public-poll', 'ballots', 'public-ballot');
  const pollRef = doc(president, 'foundations', foundationId, 'polls', 'public-poll');

  await assertFails(getDoc(memberBallot));
  await assertFails(getDocs(collection(member, 'foundations', foundationId, 'polls', 'public-poll', 'ballots')));
  await assertSucceeds(updateDoc(pollRef, { status: 'closed', closedAt: new Date() }));
  await assertSucceeds(getDoc(presidentBallot));
  await assertFails(getDoc(memberBallot));
  await assertSucceeds(updateDoc(pollRef, {
    resultsPublished: true,
    resultCounts: { 'শুক্রবার': 1, 'শনিবার': 0 },
    totalVotes: 1,
  }));
  await assertSucceeds(getDoc(memberBallot));
});

test('a new member can cast one anonymous ballot and cannot cast another', async () => {
  const memberB = asUser('member-b');
  const batch = writeBatch(memberB);
  const ballotRef = doc(memberB, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'random-anonymous-token');
  const receiptRef = doc(memberB, 'foundations', foundationId, 'polls', 'secret-poll', 'receipts', 'member-b');
  batch.set(ballotRef, { option: 'না', createdAt: new Date() });
  batch.set(receiptRef, { uid: 'member-b', ballotId: 'random-anonymous-token', createdAt: new Date() });
  await assertSucceeds(batch.commit());
  await assertSucceeds(getDoc(receiptRef));
  await assertFails(getDoc(doc(asUser('member-a'), 'foundations', foundationId, 'polls', 'secret-poll', 'receipts', 'member-b')));

  const secondBallot = writeBatch(memberB);
  secondBallot.set(doc(memberB, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'second-anonymous-token'), { option: 'হ্যাঁ', createdAt: new Date() });
  secondBallot.set(receiptRef, { uid: 'member-b', ballotId: 'second-anonymous-token', createdAt: new Date() });
  await assertFails(secondBallot.commit());
});



test('a ballot is rejected after its deadline even if the President has not changed the poll status yet', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await updateDoc(doc(context.firestore(), 'foundations', foundationId, 'polls', 'secret-poll'), {
      endAt: new Date(Date.now() - 60 * 1000),
    });
  });
  const member = asUser('member-b');
  const batch = writeBatch(member);
  const ballotRef = doc(member, 'foundations', foundationId, 'polls', 'secret-poll', 'ballots', 'late-ballot');
  const receiptRef = doc(member, 'foundations', foundationId, 'polls', 'secret-poll', 'receipts', 'member-b');
  batch.set(ballotRef, { option: 'না', createdAt: new Date() });
  batch.set(receiptRef, { uid: 'member-b', ballotId: 'late-ballot', createdAt: new Date() });
  await assertFails(batch.commit());
});

test('an admin cannot delete old notices, groups, or financial audit history', async () => {
  const admin = asUser('admin');
  const notice = doc(admin, 'foundations', foundationId, 'notices', 'old-notice');
  const group = doc(admin, 'foundations', foundationId, 'groups', 'main-group');
  const audit = doc(admin, 'foundations', foundationId, 'auditLogs', 'old-log');
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const firestore = context.firestore();
    await setDoc(doc(firestore, 'foundations', foundationId, 'notices', 'old-notice'), { title: 'পুরোনো নোটিশ', authorUid: 'president' });
    await setDoc(doc(firestore, 'foundations', foundationId, 'groups', 'main-group'), { createdBy: 'president', retentionDays: 30 });
    await setDoc(doc(firestore, 'foundations', foundationId, 'auditLogs', 'old-log'), { action: 'created', message: 'ইতিহাস', actorUid: 'president' });
  });
  await assertFails(updateDoc(notice, { title: 'বদলে দাও' }));
  await assertFails(updateDoc(group, { retentionDays: 7 }));
  await assertFails(updateDoc(audit, { message: 'পরিবর্তন' }));
  const { deleteDoc } = await import('firebase/firestore');
  await assertFails(deleteDoc(notice));
  await assertFails(deleteDoc(group));
  await assertFails(deleteDoc(audit));
});

test('audit records cannot be edited or deleted after creation', async () => {
  const president = asUser('president');
  const logRef = doc(president, 'foundations', foundationId, 'auditLogs', 'immutable-log');
  await assertSucceeds(setDoc(logRef, {
    action: 'test', message: 'পরীক্ষা', actorUid: 'president', createdAt: new Date(),
  }));
  await assertFails(updateDoc(logRef, { message: 'পরিবর্তন' }));
});
