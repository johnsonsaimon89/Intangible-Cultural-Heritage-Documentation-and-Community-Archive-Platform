importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyBuDB_jyXgVn-HxNPyMpq2FrHmGEYjs0lw",
  authDomain: "heritagemobapp.firebaseapp.com",
  projectId: "heritagemobapp",
  storageBucket: "heritagemobapp.firebasestorage.app",
  messagingSenderId: "593846252366",
  appId: "1:593846252366:web:5af483a3ea979b9500241f",
  measurementId: "G-L2TC6N90F0"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function(payload) {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);
  const notificationTitle = payload.notification.title;
  const notificationOptions = {
    body: payload.notification.body,
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});
