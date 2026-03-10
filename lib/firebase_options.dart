// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyC5HrgIKvgCrgilSawmPZtf2-3XficJHS8',
      appId: '1:662578968523:android:243fc51b14f78ea028284e',
      messagingSenderId: '662578968523',
      projectId: 'to-do-list-6aba5',
      databaseURL: 'https://to-do-list-6aba5-default-rtdb.firebaseio.com',
      storageBucket: 'to-do-list-6aba5.firebasestorage.app',
    );
  }
}