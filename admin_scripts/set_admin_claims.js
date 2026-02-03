const admin = require('firebase-admin');

// IMPORTANT: Replace with your service account credentials
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const email = process.argv[2];
const storeId = process.argv[3];

if (!email || !storeId) {
  console.log('Usage: node set_admin_claims.js <email> <storeId>');
  process.exit(1);
}

admin
  .auth()
  .getUserByEmail(email)
  .then((user) => {
    return admin.auth().setCustomUserClaims(user.uid, { admin: true, storeId: storeId });
  })
  .then(() => {
    console.log(`Successfully set admin claims for ${email} with store ID ${storeId}`);
    process.exit(0);
  })
  .catch((error) => {
    console.error('Error setting custom claims:', error);
    process.exit(1);
  });
