// SafePark Cloud Functions
//  - sendCode / verifyCode / registerWithCode: 6-digit email codes sent from SafePark.support@gmail.com
//  - submitAlert: lets a reporter alert a car's owner without ever learning who the owner is
//  - deleteMyAccount: deletes the user's data after the delete code was confirmed
//  - ai: car-help chat and timetable reading (the Anthropic key stays on the server)
//
// Secrets (set once, see README):
//   firebase functions:secrets:set GMAIL_USER          -> SafePark.support@gmail.com
//   firebase functions:secrets:set GMAIL_APP_PASSWORD  -> Gmail "app password" (16 characters)
//   firebase functions:secrets:set ANTHROPIC_API_KEY   -> only if you use the AI features

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');
const crypto = require('crypto');
const nodemailer = require('nodemailer');

admin.initializeApp();
const db = admin.firestore();

const GMAIL_USER = defineSecret('GMAIL_USER');
const GMAIL_APP_PASSWORD = defineSecret('GMAIL_APP_PASSWORD');
const ANTHROPIC_API_KEY = defineSecret('ANTHROPIC_API_KEY');

const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
const sha = (s) => crypto.createHash('sha256').update(s).digest('hex');
const PURPOSES = ['signup', 'google', 'delete'];

function requireAuth(req) {
  if (!req.auth || !req.auth.token.email) throw new HttpsError('unauthenticated', 'Please sign in first.');
  return req.auth.token.email.toLowerCase();
}

function emailFor(req, purpose) {
  if (purpose === 'signup') {
    const e = String(req.data.email || '').trim().toLowerCase();
    if (!EMAIL_RE.test(e)) throw new HttpsError('invalid-argument', 'Enter a valid email.');
    return e;
  }
  return requireAuth(req);
}

function purposeOf(req) {
  const p = String(req.data.purpose || '');
  if (!PURPOSES.includes(p)) throw new HttpsError('invalid-argument', 'Bad request.');
  return p;
}

/** Checks a code and removes it when correct. Throws if wrong, expired or tried too often. */
async function consumeCode(email, purpose, code) {
  const ref = db.collection('codes').doc(sha(`${email}|${purpose}`));
  const snap = await ref.get();
  const bad = new HttpsError('invalid-argument', 'Wrong or expired code.');
  if (!snap.exists) throw bad;
  const d = snap.data();
  if (Date.now() > d.expires || d.attempts >= 5) { await ref.delete(); throw bad; }
  if (d.hash !== sha(`${String(code).trim()}|${email}|${purpose}`)) {
    await ref.update({ attempts: admin.firestore.FieldValue.increment(1) });
    throw bad;
  }
  await ref.delete();
}

exports.sendCode = onCall({ secrets: [GMAIL_USER, GMAIL_APP_PASSWORD] }, async (req) => {
  const purpose = purposeOf(req);
  const email = emailFor(req, purpose);
  const ref = db.collection('codes').doc(sha(`${email}|${purpose}`));
  const snap = await ref.get();
  const prev = snap.exists ? snap.data() : {};
  const now = Date.now();
  if (prev.sentAt && now - prev.sentAt < 30000)
    throw new HttpsError('resource-exhausted', 'Please wait 30 seconds before asking for a new code.');
  const sameHour = prev.hourStart && now - prev.hourStart < 3600000;
  if (sameHour && (prev.sentCount || 0) >= 5)
    throw new HttpsError('resource-exhausted', 'Too many codes. Try again later.');

  const code = String(crypto.randomInt(100000, 1000000));
  await ref.set({
    hash: sha(`${code}|${email}|${purpose}`),
    expires: now + 10 * 60 * 1000,
    attempts: 0,
    sentAt: now,
    hourStart: sameHour ? prev.hourStart : now,
    sentCount: sameHour ? (prev.sentCount || 0) + 1 : 1,
  });

  const what = { signup: 'create your account', google: 'finish signing in with Google', delete: 'delete your account' }[purpose];
  const transport = nodemailer.createTransport({
    service: 'gmail',
    auth: { user: GMAIL_USER.value(), pass: GMAIL_APP_PASSWORD.value() },
  });
  await transport.sendMail({
    from: `"SafePark" <${GMAIL_USER.value()}>`,
    to: email,
    subject: 'Your SafePark verification code',
    text: `Your SafePark code is ${code}.\nUse it to ${what}. It works for 10 minutes.\nIf you did not ask for this, ignore this email.`,
    html: `<div style="font-family:system-ui,sans-serif;max-width:420px;margin:auto">
      <h2 style="color:#41594a">SafePark</h2>
      <p>Use this code to ${what}:</p>
      <p style="font-size:34px;letter-spacing:8px;font-weight:700;margin:16px 0">${code}</p>
      <p style="color:#777">It works for 10 minutes. If you did not ask for this, ignore this email.</p></div>`,
  });
  return { ok: true };
});

exports.verifyCode = onCall(async (req) => {
  const purpose = purposeOf(req);
  if (purpose === 'signup') throw new HttpsError('invalid-argument', 'Bad request.');
  const email = requireAuth(req);
  await consumeCode(email, purpose, req.data.code);
  const uid = req.auth.uid;
  if (purpose === 'google') {
    const role = req.data.role === 'guest' ? 'guest' : 'student';
    const name = String(req.data.name || req.auth.token.name || email).slice(0, 60);
    await db.collection('users').doc(uid).set(
      { email, name, role, verified: true, verified_at: Date.now() }, { merge: true });
  } else {
    // delete: allow deleteMyAccount for the next 5 minutes
    await db.collection('users').doc(uid).set({ delete_ok_until: Date.now() + 5 * 60 * 1000 }, { merge: true });
  }
  return { ok: true };
});

exports.registerWithCode = onCall(async (req) => {
  const email = String(req.data.email || '').trim().toLowerCase();
  const password = String(req.data.password || '');
  const name = String(req.data.name || '').trim().slice(0, 30);
  const role = req.data.role === 'guest' ? 'guest' : 'student';
  if (!EMAIL_RE.test(email)) throw new HttpsError('invalid-argument', 'Enter a valid email.');
  if (password.length < 6) throw new HttpsError('invalid-argument', 'Password needs 6+ characters.');
  if (!name) throw new HttpsError('invalid-argument', 'Enter your name.');
  await consumeCode(email, 'signup', req.data.code);
  let user;
  try {
    user = await admin.auth().createUser({ email, password, displayName: name, emailVerified: true });
  } catch (e) {
    if (e.code === 'auth/email-already-exists')
      throw new HttpsError('already-exists', 'That email already has an account.');
    throw new HttpsError('internal', 'Could not create the account.');
  }
  await db.collection('users').doc(user.uid).set({ email, name, role, verified: true, verified_at: Date.now() });
  return { ok: true };
});

exports.submitAlert = onCall(async (req) => {
  const reporter = requireAuth(req);
  const d = req.data || {};
  const id = Number(d.id);
  const code = String(d.code || '').toUpperCase().replace(/[^A-Z0-9-]/g, '').slice(0, 20);
  if (!Number.isSafeInteger(id) || !code) throw new HttpsError('invalid-argument', 'Bad request.');
  const car = await db.collection('cars').doc(code).get();
  if (!car.exists) return { found: false };
  const img = typeof d.img === 'string' && d.img.length < 900000 ? d.img : null;
  await db.collection('alerts').doc(String(id)).create({
    id,
    to_email: car.data().owner_email,
    reporter_email: reporter,
    car: code,
    kind: String(d.kind || 'Other').slice(0, 30),
    text: String(d.text || '').slice(0, 300),
    loc: String(d.loc || '').slice(0, 40),
    img,
    read: false,
    reply: '',
    ver: d.ver === true,
    ts: Date.now(),
    eta: null,
    rep1: false,
    fwd: false,
    fwd_to: null,
    fwd_of: null,
  });
  return { found: true };
});

exports.deleteMyAccount = onCall(async (req) => {
  const email = requireAuth(req);
  const uid = req.auth.uid;
  const u = await db.collection('users').doc(uid).get();
  if (!u.exists || !(u.data().delete_ok_until > Date.now()))
    throw new HttpsError('permission-denied', 'Confirm the code first.');
  const wipe = async (q) => { const s = await q.get(); await Promise.all(s.docs.map((x) => x.ref.delete())); };
  await wipe(db.collection('cars').where('owner_email', '==', email));
  await wipe(db.collection('alerts').where('to_email', '==', email));
  await wipe(db.collection('alerts').where('reporter_email', '==', email));
  await wipe(db.collection('reports').where('reporter_email', '==', email));
  await u.ref.delete();
  await admin.auth().deleteUser(uid);
  return { ok: true };
});

const CHAT_PROMPT =
  'You are the SafePark AI agent, an expert car mechanic and roadside-help assistant inside a parking app for university drivers. ' +
  'Answer questions about car problems clearly and practically: likely causes from most to least common, what the person can check safely, and when to see a mechanic. ' +
  'Safety first: for smoke, fire, fuel smell, brake failure, overheating or steering loss tell them to stop safely and call emergency services or a tow truck. ' +
  'Keep answers under 150 words with short lines or numbered steps. If the question is unrelated to cars or the app, politely steer back.';
const TABLE_PROMPT =
  'Read the weekly class timetable in the image. Return ONLY a JSON array, no other text. ' +
  'One item per class session: {"d": day number (0=Sunday ... 6=Saturday), "s": start time HH:MM 24h, "e": end time HH:MM 24h}.';

exports.ai = onCall({ secrets: [ANTHROPIC_API_KEY], timeoutSeconds: 60, memory: '512MiB' }, async (req) => {
  requireAuth(req);
  const mode = req.data.mode === 'timetable' ? 'timetable' : 'chat';
  const messages = Array.isArray(req.data.messages) ? req.data.messages.slice(-12) : [];
  if (!messages.length) throw new HttpsError('invalid-argument', 'Bad request.');
  const r = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      'x-api-key': ANTHROPIC_API_KEY.value(),
      'anthropic-version': '2023-06-01',
    },
    body: JSON.stringify({
      model: 'claude-sonnet-5-5',
      max_tokens: 1000,
      system: mode === 'chat' ? CHAT_PROMPT : TABLE_PROMPT,
      messages,
    }),
  });
  if (!r.ok) throw new HttpsError('unavailable', 'The AI service is not available.');
  const j = await r.json();
  const text = (j.content || []).map((c) => (c.type === 'text' ? c.text : '')).join('\n').trim();
  return { text };
});
