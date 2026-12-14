const functions = require("firebase-functions");
const admin = require("firebase-admin");
// To avoid deployment errors, do not call admin.initializeApp() in your code

// Shift times are stored as instants; this zone formats them in messages.
// Set SHIFTCOVER_TIME_ZONE in the functions environment to change it.
const TIME_ZONE = process.env.SHIFTCOVER_TIME_ZONE || "America/New_York";
const HOUR = 60 * 60 * 1000;

function fmt(ts, options) {
  if (!ts || typeof ts.toDate !== "function") return "";
  return new Intl.DateTimeFormat("en-US", {
    timeZone: TIME_ZONE,
    ...options,
  }).format(ts.toDate());
}
const dayDate = (ts) =>
  fmt(ts, { weekday: "short", month: "short", day: "numeric" });
const timeOf = (ts) => fmt(ts, { hour: "numeric", minute: "2-digit" });

async function managersOf(db, workplaceId) {
  if (!workplaceId) return [];
  const snap = await db
    .collection("workplace_members")
    .where("workplaceId", "==", workplaceId)
    .where("active", "==", true)
    .where("role", "==", "manager")
    .get();
  return snap.docs.map((d) => d.data().uid || d.id);
}

// Creates one notification per recipient (idempotent by id) and queues a push
// through FlutterFlow's ff_push_notifications for users with pushes enabled.
async function deliver(db, requestId, key, type, title, body, uids) {
  const recipients = [...new Set(uids.filter(Boolean))];
  if (!recipients.length) return;
  const created = [];
  for (const uid of recipients) {
    const ref = db
      .collection("notifications")
      .doc(`${requestId}_${key}_${uid}`);
    try {
      await ref.create({
        recipient: db.doc(`users/${uid}`),
        title,
        body,
        type,
        requestRef: db.doc(`coverage_requests/${requestId}`),
        requestId,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });
      created.push(uid);
    } catch (e) {
      if (e.code !== 6) throw e; // 6 = ALREADY_EXISTS: already sent.
    }
  }
  if (!created.length) return;
  const users = await db.getAll(...created.map((u) => db.doc(`users/${u}`)));
  const pushTo = users
    .filter((u) => u.exists && u.data().notificationsEnabled !== false)
    .map((u) => u.ref.path);
  if (!pushTo.length) return;
  await db.collection("ff_push_notifications").add({
    notification_title: title,
    notification_text: body,
    notification_sound: "default",
    user_refs: pushTo.join(","),
    initial_page_name: "RequestStatus",
    parameter_data: JSON.stringify({ requestId }),
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// Sets `flags` on the request only if its status is still `status` and none
// of the flags are set yet. Returns true when this run claimed them.
async function claimFlags(db, ref, status, flags, alreadySet) {
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const d = snap.data();
    if (!d || d.status !== status || alreadySet.some((f) => d[f] === true))
      return false;
    tx.update(ref, Object.fromEntries(flags.map((f) => [f, true])));
    return true;
  });
}

exports.coverageTimeChecks = functions.pubsub
  .schedule("every 15 minutes")
  .onRun(async () => {
    const db = admin.firestore();
    const now = Date.now();
    const snap = await db
      .collection("coverage_requests")
      .where("startAt", ">", admin.firestore.Timestamp.fromMillis(now))
      .where(
        "startAt",
        "<=",
        admin.firestore.Timestamp.fromMillis(now + 24 * HOUR),
      )
      .get();

    for (const doc of snap.docs) {
      const r = doc.data();
      const left = r.startAt.toMillis() - now;
      const date = dayDate(r.startAt);
      const start = timeOf(r.startAt);
      try {
        if (r.status === "open") {
          if (left <= 2 * HOUR && r.warned2h !== true) {
            if (
              !(await claimFlags(
                db,
                doc.ref,
                "open",
                ["warned2h", "warned24h"],
                ["warned2h"],
              ))
            )
              continue;
            const managers = await managersOf(db, r.workplaceId);
            await deliver(
              db,
              doc.id,
              "warned2h",
              "unclaimed_warning",
              "Your shift still isn't covered",
              `Your ${date} ${start} shift hasn't been claimed. It starts in under 2 hours.`,
              [r.requesterUid],
            );
            await deliver(
              db,
              doc.id,
              "warned2hMgr",
              "unclaimed_warning",
              "Shift still isn't covered",
              `${r.requesterName || "A coworker"}'s ${date} ${start} shift hasn't been claimed. It starts in under 2 hours.`,
              managers.filter((u) => u !== r.requesterUid),
            );
          } else if (left > 2 * HOUR && r.warned24h !== true) {
            if (
              !(await claimFlags(
                db,
                doc.ref,
                "open",
                ["warned24h"],
                ["warned24h"],
              ))
            )
              continue;
            const managers = await managersOf(db, r.workplaceId);
            await deliver(
              db,
              doc.id,
              "warned24h",
              "unclaimed_warning",
              "Your shift still isn't covered",
              `Your ${date} ${start} shift hasn't been claimed. It starts in under 24 hours.`,
              [r.requesterUid],
            );
            await deliver(
              db,
              doc.id,
              "warned24hMgr",
              "unclaimed_warning",
              "Shift still isn't covered",
              `${r.requesterName || "A coworker"}'s ${date} ${start} shift hasn't been claimed. It starts in under 24 hours.`,
              managers.filter((u) => u !== r.requesterUid),
            );
          }
        } else if (r.status === "pending_approval") {
          if (left > 12 * HOUR || r.approvalReminderSent === true) continue;
          if (
            !(await claimFlags(
              db,
              doc.ref,
              "pending_approval",
              ["approvalReminderSent"],
              ["approvalReminderSent"],
            ))
          )
            continue;
          const managers = await managersOf(db, r.workplaceId);
          await deliver(
            db,
            doc.id,
            "approvalReminder",
            "claim_pending",
            "Approval still needed",
            `${r.claimedByName || "A coworker"} wants to cover ${r.requesterName || "a coworker"}'s ${date} ${start} shift. It starts in under 12 hours.`,
            managers.filter((u) => u !== r.claimedByUid),
          );
        } else if (r.status === "approved") {
          if (left > 2 * HOUR || r.reminderSent === true) continue;
          if (
            !(await claimFlags(
              db,
              doc.ref,
              "approved",
              ["reminderSent"],
              ["reminderSent"],
            ))
          )
            continue;
          await deliver(
            db,
            doc.id,
            "reminder",
            "shift_reminder",
            "Shift reminder",
            `You're covering ${r.requesterName || "a coworker"}'s shift at ${start} today.`,
            [r.claimedByUid],
          );
        }
      } catch (e) {
        console.error(`coverageTimeChecks failed for ${doc.id}`, e);
      }
    }
    return null;
  });
