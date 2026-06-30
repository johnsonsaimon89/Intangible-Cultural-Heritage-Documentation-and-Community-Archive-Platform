import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return linux;
      default:
        return web;
    }
  }

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyBuDB_jyXgVn-HxNPyMpq2FrHmGEYjs0lw',
    appId: '1:593846252366:web:5af483a3ea979b9500241f',
    messagingSenderId: '593846252366',
    projectId: 'heritagemobapp',
    authDomain: 'heritagemobapp.firebaseapp.com',
    storageBucket: 'heritagemobapp.firebasestorage.app',
    measurementId: 'G-L2TC6N90F0',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyD-pr7dODFafkiGJ-Cr6Jx_T2elbK85hrI',
    appId: '1:593846252366:android:b52cbf7c708aeb5000241f',
    messagingSenderId: '593846252366',
    projectId: 'heritagemobapp',
    storageBucket: 'heritagemobapp.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyC1thIK5pv83CkXFrINz41eRzT-i3RI_LM',
    appId: '1:593846252366:ios:9a1fde319712aa8000241f',
    messagingSenderId: '593846252366',
    projectId: 'heritagemobapp',
    iosBundleId: 'HeritageMobApp',
    storageBucket: 'heritagemobapp.firebasestorage.app',
  );

  static const macos = ios;

  static const windows = FirebaseOptions(
    apiKey: 'AIzaSyBuDB_jyXgVn-HxNPyMpq2FrHmGEYjs0lw',
    appId: '1:593846252366:web:5af483a3ea979b9500241f',
    messagingSenderId: '593846252366',
    projectId: 'heritagemobapp',
    authDomain: 'heritagemobapp.firebaseapp.com',
    storageBucket: 'heritagemobapp.firebasestorage.app',
  );

  static const linux = web;
}
