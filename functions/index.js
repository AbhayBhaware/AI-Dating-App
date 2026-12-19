const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");
const { buildSystemPrompt } = require("./characters");

admin.initializeApp();
const db = admin.firestore();

const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");
const GEMINI_MODEL = "gemini-flash-latest"; // check AI Studio for the current Flash model name
const REGION = "asia-south1";
const DAILY_LIMIT = 30;       // messages per user per day (free-tier friendly)
const HISTORY_LIMIT = 20;     // last N messages sent to the AI
const MAX_INPUT_CHARS = 500;

const CRISIS_WORDS = ["suicide", "kill myself", "end my life", "self harm", "mar jaana", "jeena nahi"];
const CRISIS_REPLY =
  "I'm really sorry you're feeling this much pain, and I'm glad you told me. You deserve real support right now. " +
  "Please reach out to someone you trust, or a local helpline (in India you can call Tele-MANAS at 14416). " +
  "If you're in immediate danger, please contact emergency services. I'm here to listen too. 💙";

exports.chat = onCall(
  { secrets: [GEMINI_API_KEY], region: REGION, timeoutSeconds: 60, maxInstances: 10 },
  async (req) => {
    if (!req.auth) throw new HttpsError("unauthenticated", "Please log in.");
    const uid = req.auth.uid;

    const characterId = String(req.data?.characterId || "");
    const text = String(req.data?.text || "").trim().slice(0, MAX_INPUT_CHARS);
    if (!text) throw new HttpsError("invalid-argument", "Empty message.");

    const userDoc = await db.doc(`users/${uid}`).get();
    if (!userDoc.exists || userDoc.data().ageConfirmed !== true) {
      throw new HttpsError("failed-precondition", "Age confirmation required.");
    }

    const userName = (req.auth.token.name || "").split(" ")[0];
    const system = buildSystemPrompt(characterId, userName);
    if (!system) throw new HttpsError("invalid-argument", "Unknown character.");

    // Daily limit (UTC day)
    const day = new Date().toISOString().slice(0, 10);
    const usageRef = db.doc(`users/${uid}/usage/${day}`);
    await db.runTransaction(async (t) => {
      const snap = await t.get(usageRef);
      const count = snap.exists ? snap.data().count : 0;
      if (count >= DAILY_LIMIT) {
        throw new HttpsError("resource-exhausted", "Daily message limit reached. Come back tomorrow!");
      }
      t.set(usageRef, { count: count + 1 }, { merge: true });
    });

    const msgsRef = db.collection(`users/${uid}/chats/${characterId}/messages`);
    const now = () => admin.firestore.FieldValue.serverTimestamp();

    // Crisis shortcut: respond with care, skip the AI persona
    const lower = text.toLowerCase();
    if (CRISIS_WORDS.some((w) => lower.includes(w))) {
      await msgsRef.add({ role: "user", text, createdAt: now() });
      await msgsRef.add({ role: "model", text: CRISIS_REPLY, createdAt: now() });
      return { reply: CRISIS_REPLY };
    }

    // Load recent history
    const histSnap = await msgsRef.orderBy("createdAt", "desc").limit(HISTORY_LIMIT).get();
    const history = histSnap.docs.reverse().map((d) => ({
      role: d.data().role === "user" ? "user" : "model",
      parts: [{ text: d.data().text }],
    }));
    history.push({ role: "user", parts: [{ text }] });

    // Call Gemini (REST)
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent`;
    let reply = "";
    try {
      const res = await fetch(url, {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": GEMINI_API_KEY.value() },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: system }] },
          contents: history,
          generationConfig: { temperature: 0.9, maxOutputTokens: 300 },
        }),
      });
      if (!res.ok) {
        console.error("Gemini error", res.status, await res.text());
        throw new HttpsError("unavailable", "The AI is busy right now. Try again in a moment.");
      }
      const data = await res.json();
      reply = data?.candidates?.[0]?.content?.parts?.map((p) => p.text).join("") || "";
    } catch (e) {
      if (e instanceof HttpsError) throw e;
      console.error(e);
      throw new HttpsError("internal", "Something went wrong.");
    }

    if (!reply) reply = "Hmm, I got lost for a second 😅 Say that again?";

    await msgsRef.add({ role: "user", text, createdAt: now() });
    await msgsRef.add({ role: "model", text: reply, createdAt: now() });
    return { reply };
  }
);

// Required by Google Play: let users delete their account and data
exports.deleteAccount = onCall({ region: REGION }, async (req) => {
  if (!req.auth) throw new HttpsError("unauthenticated", "Please log in.");
  const uid = req.auth.uid;
  await db.recursiveDelete(db.doc(`users/${uid}`));
  await admin.auth().deleteUser(uid);
  return { ok: true };
});
