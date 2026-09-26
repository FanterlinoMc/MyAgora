/*
  Agora — Firebase Cloud Messaging service worker.

  This is the half of web push that runs when no tab of the app is open. Without
  this file a browser cannot be reached at all once the site is closed: the
  Firebase JS SDK looks for exactly this name at the origin root, and the SPA
  rewrite in firebase.json answers a missing file with index.html (200
  text/html), which the browser refuses to register as a worker. So its presence
  in build/web is part of the deploy check, not an optional extra.

  Nothing pushes yet. A sender still has to exist, and web push additionally
  needs the project's Web Push certificate (VAPID). The **public** half of that
  certificate goes into the <meta name="agora-fcm-vapid-key"> tag in index.html
  (or a --dart-define; see lib/services/push/push_config.dart); the private half
  and the FCM credentials stay with the CTO and the sender. Neither belongs in
  this repo. While the meta tag holds its placeholder the app asks for no web
  token, so this worker simply never receives anything.

  Two rules this file must keep:

  1. Generation. The scripts below are 9.23.0 *compat*, the same generation
     index.html hand-loads. Moving one without the other puts two Firebase SDK
     generations on the same origin (platform known issue 3).
  2. One notification, not two. A message that carries a `notification` block is
     displayed by the browser itself; showing our own as well would double it.
     The handler below returns early in that case — the same guard
     `firebaseMessagingBackgroundHandler` keeps in lib/main.dart, and the reason
     a sender should send **data-only** messages: only then can the copy be
     written in the reader's language by the app, and only then can this worker
     decide where a tap should land.

  The configuration literal is the project's public web configuration, byte for
  byte the same object as index.html's `firebaseConfig` and
  lib/firebase_options.dart's `DefaultFirebaseOptions.web`. Change all three
  together.
*/

importScripts('https://www.gstatic.com/firebasejs/9.23.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.23.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyAi0EFBQEwnmIS2fWu5gGGvNLi1CCnzWXU',
  authDomain: 'myagoraz.com',
  projectId: 'myagoraz',
  storageBucket: 'myagoraz.firebasestorage.app',
  messagingSenderId: '729176181120',
  appId: '1:729176181120:web:76330429b656a73b175965',
  measurementId: 'G-LTCWT02N2E',
});

var messaging = firebase.messaging();

function readString(value) {
  return typeof value === 'string' ? value.trim() : '';
}

/* A route the app can actually open: an in-app path, never an arbitrary URL. */
function routeFrom(data) {
  var route = readString(data.route_name) || readString(data.route);
  if (route.indexOf('/') !== 0 || route.indexOf('//') === 0) {
    return '/';
  }
  return route;
}

messaging.onBackgroundMessage(function (payload) {
  payload = payload || {};

  /* The browser has already shown this one. See rule 2 above. */
  if (payload.notification) {
    return;
  }

  var data = payload.data || {};
  var title = readString(data.title);
  var body = readString(data.body);

  /* Render nothing we cannot source: with no words there is nothing to show. */
  if (!title || !body) {
    return;
  }

  var tag =
    readString(data.notificationId) ||
    readString(data.notification_id) ||
    readString(data.conversation_id) ||
    readString(data.order_id) ||
    undefined;

  return self.registration.showNotification(title, {
    body: body,
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    /* 'auto' so an Arabic title is laid out right-to-left by the browser. */
    dir: 'auto',
    lang: readString(data.locale) || undefined,
    tag: tag,
    renotify: false,
    data: { route: routeFrom(data) },
  });
});

self.addEventListener('notificationclick', function (event) {
  event.notification.close();

  var route = (event.notification.data && event.notification.data.route) || '/';
  var target = new URL(route, self.location.origin).href;

  event.waitUntil(
    self.clients
      .matchAll({ type: 'window', includeUncontrolled: true })
      .then(function (clientList) {
        for (var i = 0; i < clientList.length; i++) {
          var client = clientList[i];
          if (client.url.indexOf(self.location.origin) !== 0) {
            continue;
          }
          return client.focus().then(function (focused) {
            var tab = focused || client;
            if (route !== '/' && tab && typeof tab.navigate === 'function') {
              return tab.navigate(target).catch(function () {
                /* Navigation can be refused; the tab is focused either way. */
              });
            }
            return undefined;
          });
        }
        return self.clients.openWindow(target);
      })
  );
});
