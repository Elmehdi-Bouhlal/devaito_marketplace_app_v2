// Firebase Cloud Messaging — Service Worker
// Placé dans web/ → copié à la racine du build automatiquement par Flutter.
// Enregistré automatiquement par le plugin firebase_messaging Flutter.

importScripts("https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js");

// Firebase SDK 10.x exige appId même dans le service worker.
// L'appId web n'est pas validé côté serveur Firebase pour FCM :
// messagingSenderId + apiKey + VAPID key suffisent pour la messagerie.
firebase.initializeApp({
  apiKey:            "AIzaSyAVH9WIcjC_r-8sbyycImXv9bw-GkrP9bs",
  authDomain:        "devaito-96bc0.firebaseapp.com",
  projectId:         "devaito-96bc0",
  storageBucket:     "devaito-96bc0.firebasestorage.app",
  messagingSenderId: "618303651834",
  appId:             "1:618303651834:web:0000000000000000",
});

const messaging = firebase.messaging();

// ── Notifications en arrière-plan ─────────────────────────────────────────
// Déclenché quand l'onglet est fermé ou inactif.
messaging.onBackgroundMessage(function (payload) {
  console.log("[FCM SW] Message arrière-plan reçu :", payload);

  const title   = payload.notification?.title ?? "Nouvelle notification";
  const options = {
    body:  payload.notification?.body ?? "",
    icon:  "/icons/Icon-192.png",
    badge: "/icons/Icon-192.png",
    data:  payload.data ?? {},
  };

  self.registration.showNotification(title, options);
});
