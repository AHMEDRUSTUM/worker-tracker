// functions/index.js — مرحلة D (الكود الكامل)
const { onRequest } = require('firebase-functions/v2/https');
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const logger = require('firebase-functions/logger');
const admin = require('firebase-admin');
admin.initializeApp();

// الاستيراد “الصحيح” مع v12
const { getFirestore, FieldValue, Timestamp } = require('firebase-admin/firestore');
const db = getFirestore();

exports.ping = onRequest({ region: 'europe-west3' }, (req, res) => {
  res.status(200).send('pong');
});

exports.onSessionWrite = onDocumentWritten(
  {
    document: 'sessions/{sid}',
    region: 'europe-west3',
    timeoutSeconds: 60,
    memory: '256MiB',
  },
  async (event) => {
    try {
      const before = event.data.before?.data() || null;
      const after  = event.data.after?.data()  || null;
      if (!after) return;

      const workerId = after.workerId;
      const startedAtTs = after.startedAt;
      if (!workerId || !startedAtTs) return;

      const startedAt =
        startedAtTs instanceof Timestamp ? startedAtTs.toDate() : new Date(startedAtTs);

      const ymdStr = startedAt.toISOString().slice(0,10).replace(/-/g,''); // "YYYYMMDD"
      const ymdNum = Number(ymdStr);
      const reportId = `${workerId}_${ymdStr}`;
      const reportRef = db.collection('reports').doc(reportId);

      const prevEff = Number(before?.effectiveSeconds ?? 0) || 0;
      const newEff  = Number(after?.effectiveSeconds ?? 0) || 0;
      const delta   = Math.max(0, newEff - prevEff);

      await db.runTransaction(async (tx) => {
        const snap = await tx.get(reportRef);
        const base = snap.exists ? snap.data() : { workerId, yyyymmdd: ymdNum, totalSeconds: 0, sessions: 0 };

        const sessionsInc = before ? 0 : 1;

        tx.set(
          reportRef,
          {
            workerId,
            yyyymmdd: ymdNum,
            yyyymmddStr: ymdStr,
            totalSeconds: (base.totalSeconds || 0) + delta,
            sessions: (base.sessions || 0) + sessionsInc,
            updatedAt: FieldValue.serverTimestamp(),
          },
          { merge: true }
        );
      });

      logger.info(`Updated report ${reportId} by +${delta}s`);
    } catch (err) {
      logger.error('onSessionWrite error', err);
    }
  }
);
