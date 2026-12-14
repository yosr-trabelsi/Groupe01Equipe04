require('dotenv').config({
  path: require('path').resolve(__dirname, '../.env'),
});

const admin = require('firebase-admin');
const firebase = require('../src/config/firebase');

const { db, firebaseConfigured } = firebase;
if (!firebaseConfigured || !db) {
  console.error('Firebase est désactivé. Vérifie FIREBASE_ENABLED=true dans backend/.env');
  process.exit(1);
}
const auth = firebase.auth || admin.auth();

// Usage : node scripts\seed_admin.js [email] [motDePasse]
const EMAIL = process.argv[2] || 'admin@campussave.demo';
const PASSWORD = process.argv[3] || 'Admin@2026';
const NAME = 'Administrateur CampusSave';

const notFound = (e) => e && e.code === 'auth/user-not-found';

async function run() {
  let uid;
  try {
    const existing = await auth.getUserByEmail(EMAIL);
    uid = existing.uid;
    await auth.updateUser(uid, { password: PASSWORD });
    console.log('Compte existant : mot de passe mis à jour.');
  } catch (e) {
    if (!notFound(e)) throw e;
    const created = await auth.createUser({
      email: EMAIL,
      password: PASSWORD,
      displayName: NAME,
      emailVerified: true,
    });
    uid = created.uid;
    console.log('Compte créé.');
  }

  const ref = db.collection('users').doc(uid);
  const snap = await ref.get();
  const data = {
    uid,
    email: EMAIL,
    role: 'admin',
    approvalStatus: 'approved',
    isActive: true,
    updatedAt: new Date().toISOString(),
  };
  if (!snap.exists) {
    data.name = NAME;
    data.phone = '';
    data.createdAt = new Date().toISOString();
  }
  await ref.set(data, { merge: true });

  console.log(`\nAdmin prêt : ${EMAIL}`);
  console.log(`Mot de passe : ${PASSWORD}`);
}

run()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('Erreur :', err.message);
    process.exit(1);
  });