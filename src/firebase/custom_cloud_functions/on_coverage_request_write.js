const functions = require("firebase-functions");
const admin = require("firebase-admin");
// To avoid deployment errors, do not call admin.initializeApp() in your code

// Shift times are stored as instants; this zone formats them in messages.
// Set SHIFTCOVER_TIME_ZONE in the functions environment to change it.
const TIME_ZONE = process.env.SHIFTCOVER_TIME_ZONE || "America/New_York";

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

// Active members of the workplace, with role and job title.
async function workplaceMembers(db, workplaceId) {
  if (!workplaceId) return [];
  const snap = await db
    .collection("workplace_members")
    .where("workplaceId", "==", workplaceId)
    .where("active", "==", true)
    .get();
  const members = snap.docs.map((d) => ({
    uid: d.data().uid || d.id,
    role: d.data().role,
    jobRole: d.data().jobRole,
  }));
  const missing = members.filter((m) => !m.jobRole);
  if (missing.length) {
    const users = await db.getAll(
      ...missing.map((m) => db.doc(`users/${m.uid}`)),
    );
    users.forEach((u, i) => {
      missing[i].jobRole = u.exists ? u.data().jobRole || "" : "";
    });
  }
  return members;
}

const sameRole = (a, b) =>
  (a || "").trim().toLowerCase() !== "" &&
  (a || "").trim().toLowerCase() === (b || "").trim().toLowerCase();

// Creates one notification per recipient (idempotent by id) and queues a push
// through FlutterFlow's ff_push_notifications for users with pushes enabled.
async function deliver(db, requestId, key, type, title, body, uids, actorUid) {
  const recipients = [...new Set(uids.filter((u) => u && u !== actorUid))];
  if (!recipients.length) return;
  const created = [];
  for (const uid of recipients) {
    const ref = db
      .collection("notifications")
      .doc(`${key}_${uid}`.replace(/\//g, "_"));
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
      if (e.code !== 6) throw e; // 6 = ALREADY_EXISTS: a retried event.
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

exports.onCoverageRequestWrite = functions.firestore
  .document("coverage_requests/{requestId}")
  .onWrite(async (change, context) => {
    if (!change.after.exists) return;
    const db = admin.firestore();
    const id = context.params.requestId;
    const r = change.after.data();
    const before = change.before.exists ? change.before.data() : null;
    if (before && before.status === r.status) return; // only status changes
    const key = context.eventId;
    const members = await workplaceMembers(db, r.workplaceId);
    const managers = members
      .filter((m) => m.role === "manager")
      .map((m) => m.uid);
    const requester = r.requesterName || "A coworker";
    const claimer = r.claimedByName || "A coworker";
    const date = dayDate(r.startAt);

    if (!before) {
      if (r.status && r.status !== "open") return;
      const sameJob = members
        .filter((m) => m.role !== "manager" && sameRole(m.jobRole, r.jobRole))
        .map((m) => m.uid);
      await deliver(
        db,
        id,
        `${key}_posted`,
        "shift_posted",
        "New shift available",
        `${requester} needs cover for ${r.jobRole || "a shift"}, ${date} ${timeOf(r.startAt)}-${timeOf(r.endAt)}.`,
        [...managers, ...sameJob],
        r.requesterUid,
      );
      return;
    }

    switch (r.status) {
      case "pending_approval":
        await deliver(
          db,
          id,
          `${key}_claimed`,
          "shift_claimed",
          "Your shift was claimed",
          `${claimer} claimed your ${date} shift. Waiting for manager approval.`,
          [r.requesterUid],
          r.claimedByUid,
        );
        await deliver(
          db,
          id,
          `${key}_pending`,
          "claim_pending",
          "Approval needed",
          `${claimer} wants to cover ${requester}'s ${date} shift.`,
          managers.filter((u) => u !== r.requesterUid),
          r.claimedByUid,
        );
        break;
      case "approved":
        await deliver(
          db,
          id,
          `${key}_approvedReq`,
          "request_approved",
          "Coverage approved",
          `${claimer} is now covering your ${date} shift.`,
          [r.requesterUid],
          r.reviewedByUid,
        );
        await deliver(
          db,
          id,
          `${key}_approvedClaim`,
          "request_approved",
          "Shift approved",
          `The ${date} shift is now yours.`,
          [r.claimedByUid],
          r.reviewedByUid,
        );
        break;
      case "rejected":
        await deliver(
          db,
          id,
          `${key}_rejectedReq`,
          "request_rejected",
          "Coverage rejected",
          `Your ${date} shift is still yours. You can post it again.`,
          [r.requesterUid],
          r.reviewedByUid,
        );
        await deliver(
          db,
          id,
          `${key}_rejectedClaim`,
          "request_rejected",
          "Claim not approved",
          `Your claim for the ${date} shift was not approved.`,
          [r.claimedByUid || before.claimedByUid],
          r.reviewedByUid,
        );
        break;
      case "withdrawn":
        await deliver(
          db,
          id,
          `${key}_withdrawn`,
          "request_cancelled",
          "Shift request cancelled",
          `${requester} cancelled their cover request for the ${date} shift.`,
          [r.claimedByUid || before.claimedByUid, ...managers],
          r.requesterUid,
        );
        break;
      default:
        break;
    }
  });
