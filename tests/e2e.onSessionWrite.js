// tests/e2e.onSessionWrite.js
// اختبار تكاملي لفنكشن onSessionWrite يعمل على Emulator

const admin = require('firebase-admin');

// emulators:exec يضبط GCLOUD_PROJECT و FIRESTORE_EMULATOR_HOST تلقائيًا.
// نعمل fallback لو شغلت السكربت يدويًا.
process.env.GCLOUD_PROJECT = process.env.GCLOUD_PROJECT || 'workertracker-f2358';
process.env.FIRESTORE_EMULATOR_HOST = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';

if (admin.apps.length === 0) {
  admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
}
const db = admin.firestore();

function sleep(ms) {
  return new Promise((res) => setTimeout(res, ms));
}

function yyyymmddFrom(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return parseInt(`${y}${m}${d}`, 10);
}

async function waitForReport(id, { timeoutMs = 8000, intervalMs = 300 } = {}) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const snap = await db.collection('reports').doc(id).get();
    if (snap.exists) return snap.data();
    await sleep(intervalMs);
  }
  return null;
}

(async () => {
  const workerId = 'uid_sami_test';
  const today = new Date();
  const ymd = yyyymmddFrom(today);
  const reportId = `${workerId}_${String(ymd)}`;

  // نظّف أي بيانات قديمة
  try { await db.collection('reports').doc(reportId).delete(); } catch {}
  // (اختياري) لو عندك جلسات سابقة بنفس ID
  // انتبه: حذف sessions جماعيًا يتطلب استعلام/دفعات؛ نكتفي بتجربة IDs جديدة.

  // 1) أنشئ جلسة جديدة (effectiveSeconds = 0)
  const sessionRef = await db.collection('sessions').add({
    workerId,
    siteId: 'site_primary',
    startedAt: admin.firestore.Timestamp.fromDate(today),
    endedAt: null,
    effectiveSeconds: 0,
    state: 'running',
    lastResumedAt: admin.firestore.Timestamp.fromDate(today),
    lastPausedAt: null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // امنح الفنكشن لحظات
  await sleep(500);

  // 2) عدّل نفس الجلسة: زوّد effectiveSeconds إلى 120
  await db.collection('sessions').doc(sessionRef.id).update({
    effectiveSeconds: 120,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // 3) انتظر توليد/تحديث التقرير
  const rep = await waitForReport(reportId, { timeoutMs: 8000, intervalMs: 300 });

  if (!rep) {
    console.error('❌ FAIL: لم يتم العثور على تقرير', reportId);
    process.exit(1);
  }

  const okTotal = rep.totalSeconds === 120;
  const okCount = rep.sessions >= 1; // أول إنشاء في اليوم يزيد 1
  const okYmd   = Number.isInteger(rep.yyyymmdd);
  if (okTotal && okCount) {
    console.log('✅ PASS:', reportId, rep);
    process.exit(0);
  } else {
    console.error('❌ FAIL: تقرير غير متوقع', rep);
    process.exit(2);
  }
})().catch((e) => {
  console.error('❌ FAIL: Exception', e);
  process.exit(3);
});


