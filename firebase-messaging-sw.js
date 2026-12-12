// Service worker for background push. Must sit next to index.html at the site root.
// Paste the same values as in connector.js firebaseConfig.
importScripts("https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js");
firebase.initializeApp({
  apiKey: "AIzaSyD5HN7zwnctqPnB5U-J4Py0Vj5tKReNgt0",
  authDomain: "foundation-project-bbb98.firebaseapp.com",
  projectId: "foundation-project-bbb98",
  storageBucket: "foundation-project-bbb98.firebasestorage.app",
  messagingSenderId: "328672393584",
  appId: "1:328672393584:web:f1d852e42111a898b0f7b5",
});
firebase.messaging();
