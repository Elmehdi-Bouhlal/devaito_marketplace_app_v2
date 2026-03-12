// ignore_for_file: lines_longer_than_80_chars, avoid_classes_with_only_static_members
// Configuration Firebase par plateforme — équivalent de `flutterfire configure`
//
// Web : pas d'app web enregistrée dans Firebase Console.
// Le plugin firebase_core exige un appId non-null, mais Firebase ne valide
// PAS ce champ côté serveur pour FCM. On utilise un identifiant construit
// avec le project_number. Pour les autres features Firebase (Analytics, etc.)
// il faudrait enregistrer une vraie app web.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions : plateforme non supportée → $defaultTargetPlatform',
        );
    }
  }

  // ── Web ───────────────────────────────────────────────────────────────────
  // L'appId web n'est pas validé par Firebase pour FCM.
  // messagingSenderId + apiKey + VAPID key (dans fcm_service.dart) suffisent.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAVH9WIcjC_r-8sbyycImXv9bw-GkrP9bs',
    appId: '1:618303651834:web:0000000000000000',
    messagingSenderId: '618303651834',
    projectId: 'devaito-96bc0',
    authDomain: 'devaito-96bc0.firebaseapp.com',
    storageBucket: 'devaito-96bc0.firebasestorage.app',
  );

  // ── Android ───────────────────────────────────────────────────────────────
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAVH9WIcjC_r-8sbyycImXv9bw-GkrP9bs',
    appId: '1:618303651834:android:30cda4b94ece3c13be6e43',
    messagingSenderId: '618303651834',
    projectId: 'devaito-96bc0',
    storageBucket: 'devaito-96bc0.firebasestorage.app',
  );

  // ── iOS ───────────────────────────────────────────────────────────────────
  // À compléter si iOS est ciblé (GoogleService-Info.plist → Project Settings)
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAVH9WIcjC_r-8sbyycImXv9bw-GkrP9bs',
    appId: 'REMPLACER_PAR_IOS_APP_ID',
    messagingSenderId: '618303651834',
    projectId: 'devaito-96bc0',
    storageBucket: 'devaito-96bc0.firebasestorage.app',
    iosBundleId: 'com.devaito.app_builder',
  );
}
