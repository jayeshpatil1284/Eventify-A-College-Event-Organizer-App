const admin = require("firebase-admin");
const functions = require("firebase-functions/v1");
const { CloudTasksClient } = require("@google-cloud/tasks");
const client = new CloudTasksClient();

const serviceAccount = require("./eventify-18035-e59ac3de4cbd.json"); // your downloaded credentials

const PROJECT_ID = "eventify-18035";
const LOCATION = "asia-south1";
const QUEUE = "event-reminders";

// Initialize Firebase Admin SDK
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: "eventify-18035", // make sure this is your exact project ID
});

// Cloud Function to get all users
exports.getAllAuthUsers = functions
.region("asia-south1").https.onCall(async (data, context) => {
  try {
    const users = [];
    const listUsersResult = await admin.auth().listUsers();

    // Iterate through users and store their email
    listUsersResult.users.forEach((user) => {
      users.push({
        uid: user.uid,
        email: user.email,
      });
    });

    return { users };
  } catch (error) {
    throw new functions.https.HttpsError(
      "internal",
      "Failed to fetch users",
      error
    );
  }
});
exports.sendNewEventNotification = functions
  .region(LOCATION)
  .firestore.document("Events/{eventId}")
  .onWrite(async (change, context) => {
    const eventId = context.params.eventId;
    const afterData = change.after.exists ? change.after.data() : null;

    if (!afterData) return null;

    const { title, date, time, selected_branches, selected_years } = afterData;
    const eventDateTime = getEventTimestamp(date, time);
    const eventBranches = selected_branches || [];
    const eventYears = selected_years || [];

    // Send immediate notification
    await sendToEligibleStudents(title, date, time, eventBranches, eventYears);

    // Schedule reminders
    await scheduleReminder("3_days", eventId, eventDateTime, -3 * 24 * 60 * 60);   // 3 days
    await scheduleReminder("1_day", eventId, eventDateTime, -1 * 24 * 60 * 60);    // 1 day
    await scheduleReminder("3_hours", eventId, eventDateTime, -3 * 60 * 60);       // 3 hours

    return null;
  });

function getEventTimestamp(dateStr, timeStr) {
  const [year, month, day] = dateStr.split("-").map(Number);
  let [hour, minute] = timeStr.split(":");
  minute = parseInt(minute.slice(0, 2));
  const isPM = timeStr.toUpperCase().includes("PM");

  hour = parseInt(hour);
  if (isPM && hour !== 12) hour += 12;
  if (!isPM && hour === 12) hour = 0;

  return new Date(Date.UTC(year, month - 1, day, hour, minute));
}

async function scheduleReminder(type, eventId, eventDateTime, offsetInSeconds) {
  const scheduledTime = new Date(eventDateTime.getTime() + offsetInSeconds * 1000);
  if (scheduledTime < new Date()) {
    console.log(`⚠️ ${type} reminder time has passed for event ${eventId}`);
    return;
  }

  const payload = {
    eventId,
    type,
  };

  const task = {
    httpRequest: {
      httpMethod: "POST",
      url: `https://${LOCATION}-${PROJECT_ID}.cloudfunctions.net/sendReminderNotification`,
      headers: { "Content-Type": "application/json" },
      body: Buffer.from(JSON.stringify(payload)).toString("base64"),
    },
    scheduleTime: { seconds: Math.floor(scheduledTime.getTime() / 1000) },
  };

  const parent = client.queuePath(PROJECT_ID, LOCATION, QUEUE);
  await client.createTask({ parent, task });

  console.log(`📅 Scheduled ${type} reminder for event ${eventId} at ${scheduledTime.toISOString()}`);
}

exports.sendReminderNotification = functions
  .region(LOCATION)
  .https.onRequest(async (req, res) => {
    const { eventId, type } = req.body;

    if (!eventId || !type) {
      return res.status(400).send("Missing eventId or type");
    }

    const doc = await admin.firestore().doc(`Events/${eventId}`).get();
    if (!doc.exists) return res.status(404).send("Event not found");

    const data = doc.data();
    const { title, date, time, selected_branches, selected_years } = data;

    let prefix = "⏰ Reminder:";
    if (type === "3_days") prefix = "⏰ Reminder: 3 days left!";
    else if (type === "1_day") prefix = "⏰ Reminder: 1 day left!";
    else if (type === "3_hours") prefix = "⏰ Reminder: Only 3 hours left!";

    const body = `${prefix} "${title}" starts at ${time} on ${formatDate(date)}`;
    await sendToEligibleStudents(title, date, time, selected_branches, selected_years, body);

    res.status(200).send("Reminder sent");
  });

function formatDate(dateStr) {
  const [y, m, d] = dateStr.split("-");
  return `${d}-${m}-${y}`;
}

async function sendToEligibleStudents(title, date, time, branches, years, customBody = null) {
  const studentsRef = admin.firestore().collection("students");
  const studentsSnapshot = await studentsRef.get();
  const tokens = [];

  for (const studentDoc of studentsSnapshot.docs) {
    const profileRef = studentDoc.ref.collection("Profile").doc("Profile");
    const profileSnap = await profileRef.get();

    if (!profileSnap.exists) continue;
    const profile = profileSnap.data();

    if (branches.includes(profile.Branch) && years.includes(profile.Year)) {
      const studentData = studentDoc.data();
      if (studentData.FCMToken) tokens.push(studentData.FCMToken);
    }
  }

  for (const token of tokens) {
    await admin.messaging().send({
      token,
      notification: {
        title: "📢 Event Reminder",
        body: customBody ?? `📅 "${title}" is scheduled on ${formatDate(date)} at ${time}.`,
      },
      data: {
        click_action: "FLUTTER_NOTIFICATION_CLICK"
      }
    });
  }

  console.log(`📤 Sent notification to ${tokens.length} students.`);
}

exports.sendPostEventNotifications = functions
  .region("asia-south1")
  .pubsub
  .schedule("every day 08:00")
  .timeZone("Asia/Kolkata")
  .onRun(async (context) => {
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const formattedDate = yesterday.toISOString().split("T")[0]; // "YYYY-MM-DD"

    const eventsSnapshot = await admin.firestore()
      .collection("Events")
      .where("date", "==", formattedDate)
      .get();

    if (eventsSnapshot.empty) {
      console.log("No events found for yesterday.");
      return null;
    }

    for (const eventDoc of eventsSnapshot.docs) {
      const eventData = eventDoc.data();
      const eventId = eventDoc.id;
      const eventTitle = eventData.title || "an event";

      const registrationsRef = admin.firestore()
        .collection("Event Registration")
        .doc(eventId)
        .collection("Student Registration");

      const studentsSnap = await registrationsRef.get();
      const tokens = [];

      for (const studentDoc of studentsSnap.docs) {
        const zprn = studentDoc.id;

        const studentRef = admin.firestore().collection("students").doc(zprn);
        const studentData = (await studentRef.get()).data();

        if (studentData && studentData.FCMToken) {
          tokens.push(studentData.FCMToken);
        }
      }

      for (const token of tokens) {
        try {
          // Notification 1: Feedback Form
          await admin.messaging().send({
            token,
            notification: {
              title: "Share Your Feedback!",
              body: `We’d love your feedback on "${eventTitle}".`,
            },
            data: {
              click_action: "FLUTTER_NOTIFICATION_CLICK",
              type: "feedback",
              eventId,
            },
          });

          // Notification 2: Participation Certificate
          await admin.messaging().send({
            token,
            notification: {
              title: "🎉 Certificate Available!",
              body: `Your certificate for "${eventTitle}" is now ready.`,
            },
            data: {
              click_action: "FLUTTER_NOTIFICATION_CLICK",
              type: "certificate",
              eventId,
            },
          });

          console.log(`✅ Sent both notifications to token: ${token}`);
        } catch (error) {
          console.error(`❌ Error sending to token ${token}:`, error.message);
        }
      }

      console.log(`🎯 Notifications sent for event: ${eventTitle}`);
    }

    return null;
  });
