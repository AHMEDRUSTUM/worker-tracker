/**
 * هذا الكود هو "المحاسب الذكي" بلغة JavaScript
 */

const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

// تهيئة التطبيق للتعامل مع قاعدة البيانات
initializeApp();

exports.onSessionWrite = onDocumentWritten(
  {
    document: "sessions/{sessionId}", // مراقبة جدول الجلسات
    region: "europe-west3",           // تحديد المنطقة (مهم جداً)
  },
  async (event) => {
    // 1. استخراج البيانات الجديدة والقديمة
    const newDoc = event.data.after;
    const oldDoc = event.data.before;

    // إذا تم حذف الوثيقة، لا نفعل شيئاً
    if (!newDoc.exists) return;

    const newData = newDoc.data();
    const oldData = oldDoc ? oldDoc.data() : {};

    // 2. قراءة الحالة (Status)
    const currentStatus = newData.state;
    const previousStatus = oldData.state;

    // 3. الشرط الذكي: هل انتهت الجلسة الآن؟
    // (الحالة الحالية ended والحالة السابقة لم تكن ended)
    if (currentStatus === "ended" && previousStatus !== "ended") {
      
      const workerId = newData.workerId;
      const effectiveSeconds = newData.effectiveSeconds || 0;
      
      // التعامل مع التاريخ (Firestore Timestamp to Date)
      const endedAtTimestamp = newData.endedAt;
      
      if (!workerId || !endedAtTimestamp) {
        console.log("بيانات ناقصة (workerId أو endedAt غير موجود)");
        return;
      }

      // تحويل التاريخ لحساب المفتاح YYYYMMDD
      const date = endedAtTimestamp.toDate(); 
      const yyyy = date.getFullYear();
      // getMonth() يبدأ من 0 لذلك نضيف 1
      const mm = String(date.getMonth() + 1).padStart(2, '0'); 
      const dd = String(date.getDate()).padStart(2, '0');
      
      // النتيجة رقم مثل: 20231127
      const yyyymmdd = parseInt(`${yyyy}${mm}${dd}`); 

      const reportId = `${yyyymmdd}_${workerId}`;
      const db = getFirestore();

      // 4. تحديث التقرير (تراكمي)
      const reportRef = db.collection("daily_reports").doc(reportId);

      // نستخدم set مع merge للتحديث أو الإنشاء
      await reportRef.set(
        {
          workerId: workerId,
          yyyymmdd: yyyymmdd,
          // زيادة العداد بـ 1
          sessionsCount: FieldValue.increment(1),
          // زيادة الثواني
          effectiveSeconds: FieldValue.increment(effectiveSeconds),
          // تحديث وقت التعديل
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      console.log(`تم تحديث التقرير للعامل ${workerId} لتاريخ ${yyyymmdd}`);
    }
  }
);