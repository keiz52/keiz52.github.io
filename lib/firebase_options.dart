import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  // Определение платформы
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError('Платформа не поддерживается');
  }

  // Настройки веб-версии
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDX0WQey6rcCV9npyMvc6TUxUpZhsL8Wqk',
    appId: '1:219230955934:web:db7969f4474c0b4ac40e8f',
    messagingSenderId: '219230955934',
    projectId: 'auth-ecb80',
    authDomain: 'auth-ecb80.firebaseapp.com',
    databaseURL: 'https://auth-ecb80-default-rtdb.firebaseio.com',
    storageBucket: 'auth-ecb80.firebasestorage.app',
    measurementId: 'G-MC7XB013PK',
  );

  // Настройки Android-версии
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDUFpEMk2tNUYuz3lf_lrjo8dgq7DIy3lQ',
    appId: '1:219230955934:android:eded4b37b85c083fc40e8f',
    messagingSenderId: '219230955934',
    projectId: 'auth-ecb80',
    databaseURL: 'https://auth-ecb80-default-rtdb.firebaseio.com',
    storageBucket: 'auth-ecb80.firebasestorage.app',
  );
}
