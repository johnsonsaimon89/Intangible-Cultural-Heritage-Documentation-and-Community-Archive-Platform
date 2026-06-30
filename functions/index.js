const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

admin.initializeApp();

const db = admin.firestore();

async function requireAdmin(uid) {
  if (!uid) {
    throw new HttpsError('unauthenticated', 'Sign in is required.');
  }
  const snapshot = await db.collection('users').doc(uid).get();
  if (snapshot.data()?.role !== 'admin') {
    throw new HttpsError('permission-denied', 'Only system admins can perform this action.');
  }
}

exports.createStaffUser = onCall(async (request) => {
  await requireAdmin(request.auth?.uid);

  const { email, password, fullName, role } = request.data ?? {};
  if (!email || !password || !fullName || !['reviewer', 'admin'].includes(role)) {
    throw new HttpsError('invalid-argument', 'Provide fullName, email, password, and reviewer/admin role.');
  }

  const user = await admin.auth().createUser({
    email,
    password,
    displayName: fullName,
  });

  await db.collection('users').doc(user.uid).set({
    id: user.uid,
    uid: user.uid,
    full_name: fullName,
    email,
    role,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
    created_by: request.auth.uid,
  });

  return { uid: user.uid };
});

exports.setUserRole = onCall(async (request) => {
  await requireAdmin(request.auth?.uid);

  const { userId, role } = request.data ?? {};
  if (!userId || !['user', 'reviewer', 'admin'].includes(role)) {
    throw new HttpsError('invalid-argument', 'Provide userId and a valid role.');
  }
  if (userId === request.auth.uid && role !== 'admin') {
    throw new HttpsError('failed-precondition', 'Admins cannot demote themselves.');
  }

  await db.collection('users').doc(userId).update({
    role,
    updated_at: admin.firestore.FieldValue.serverTimestamp(),
    updated_by: request.auth.uid,
  });

  return { ok: true };
});

const { onDocumentUpdated } = require('firebase-functions/v2/firestore');

exports.onResourceStatusChanged = onDocumentUpdated('cultural_resources/{docId}', async (event) => {
  const newValue = event.data.after.data();
  const previousValue = event.data.before.data();

  if (newValue.status === previousValue.status) return null;

  const submitterId = newValue.user_id;
  if (!submitterId) return null;

  const userDoc = await db.collection('users').doc(submitterId).get();
  if (!userDoc.exists) return null;
  
  const token = userDoc.data().fcm_token;
  if (!token) return null;

  const status = newValue.status;
  const title = 'Submission Update';
  let body = `Your submission "${newValue.title}" is now ${status}.`;

  if (status === 'rejected' && newValue.review_notes) {
    body += ` Reason: ${newValue.review_notes}`;
  }

  const message = {
    notification: { title, body },
    token: token
  };

  await db.collection('users').doc(submitterId).collection('notifications').add({
    title,
    body,
    resource_id: event.params.docId,
    read: false,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });

  try {
    const response = await admin.messaging().send(message);
    console.log('Successfully sent message:', response);
  } catch (error) {
    console.log('Error sending message:', error);
  }

  return null;
});

const { onDocumentCreated } = require('firebase-functions/v2/firestore');

// We don't have a subcollection for likes in the cultural_resources document right now,
// wait, the likes are an ARRAY field in cultural_resources document. 
// So I should trigger onDocumentUpdated for likes!
exports.onResourceLikedOrCommented = onDocumentUpdated('cultural_resources/{docId}', async (event) => {
  const newValue = event.data.after.data();
  const previousValue = event.data.before.data();

  // Handle Likes
  const previousLikes = previousValue.likes || [];
  const currentLikes = newValue.likes || [];
  
  if (currentLikes.length > previousLikes.length) {
    // Find the new like
    const newLikers = currentLikes.filter(userId => !previousLikes.includes(userId));
    if (newLikers.length > 0) {
      const likerId = newLikers[0];
      const submitterId = newValue.user_id;

      if (likerId !== submitterId) {
        // Find liker name
        const likerDoc = await db.collection('users').doc(likerId).get();
        const likerName = likerDoc.exists ? (likerDoc.data().full_name || 'Someone') : 'Someone';

        // Find submitter token
        const submitterDoc = await db.collection('users').doc(submitterId).get();
        if (submitterDoc.exists && submitterDoc.data().fcm_token) {
          const token = submitterDoc.data().fcm_token;
          const title = 'New Like';
          const body = `${likerName} liked your post "${newValue.title}".`;

          try {
            await admin.messaging().send({ notification: { title, body }, token });
          } catch (e) { console.error('FCM Error:', e); }
        }
      }
    }
  }

  // Comments are stored in a subcollection, so they need their own trigger!
});

exports.onPostCommented = onDocumentCreated('cultural_resources/{docId}/comments/{commentId}', async (event) => {
  const commentData = event.data.data();
  const resourceId = event.params.docId;
  const commenterId = commentData.user_id;
  const commenterName = commentData.user_name || 'Someone';

  const resourceDoc = await db.collection('cultural_resources').doc(resourceId).get();
  if (!resourceDoc.exists) return null;

  const submitterId = resourceDoc.data().user_id;
  const resourceTitle = resourceDoc.data().title || 'your post';

  if (submitterId && submitterId !== commenterId) {
    const submitterDoc = await db.collection('users').doc(submitterId).get();
    if (submitterDoc.exists && submitterDoc.data().fcm_token) {
      const token = submitterDoc.data().fcm_token;
      const title = 'New Comment';
      const body = `${commenterName} commented on "${resourceTitle}": "${commentData.text}"`;

      try {
        await admin.messaging().send({ notification: { title, body }, token });
      } catch (e) { console.error('FCM Error:', e); }
    }
  }
  return null;
});
