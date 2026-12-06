import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../data/safebunk_repository.dart';

enum SyncStatus {
  offlineMode,
  readyNotSignedIn,
  syncing,
  synced,
  error,
}

class CloudSyncService {
  final SafeBunkRepository repository;
  bool _firebaseAvailable = false;

  CloudSyncService(this.repository);

  bool get isFirebaseAvailable => _firebaseAvailable;

  User? get currentUser =>
      _firebaseAvailable ? FirebaseAuth.instance.currentUser : null;

  Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseAvailable = Firebase.apps.isNotEmpty;
    } catch (e) {
      // App is strictly offline-first; if Firebase isn't configured in
      // google-services.json yet, run cleanly in local offline mode.
      _firebaseAvailable = false;
      debugPrint('Firebase not configured, running in offline-first mode: $e');
    }
  }

  Future<bool> hasConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<String?> signInWithEmail(String email, String password) async {
    if (!_firebaseAvailable) {
      return 'Cloud sync requires Firebase project configuration (google-services.json). Local offline mode remains active.';
    }
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign-in failed.';
    } catch (e) {
      return 'Sign-in failed: $e';
    }
  }

  Future<String?> registerWithEmail(String email, String password) async {
    if (!_firebaseAvailable) {
      return 'Cloud sync requires Firebase project configuration (google-services.json). Local offline mode remains active.';
    }
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Registration failed.';
    } catch (e) {
      return 'Registration failed: $e';
    }
  }

  Future<void> signOut() async {
    if (!_firebaseAvailable) return;
    await FirebaseAuth.instance.signOut();
  }

  Future<String> pushLocalSnapshotToCloud() async {
    if (!_firebaseAvailable) {
      return 'Offline mode active (Firebase not configured). Local SQLite data is safe.';
    }
    final user = currentUser;
    if (user == null) {
      return 'Sign in to sync your SafeBunk data to the cloud.';
    }
    if (!await hasConnectivity()) {
      return 'No internet connection. Changes are saved locally and will sync when online.';
    }
    final backup = await repository.exportBackupJson();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('safebunk_backups')
        .doc('latest')
        .set(backup);

    final settings = await repository.getAppSettings();
    await repository.saveAppSettings(
      settings.copyWith(lastSyncAt: DateTime.now()),
    );
    return 'Cloud sync completed successfully.';
  }

  Future<String> pullCloudSnapshotToLocal() async {
    if (!_firebaseAvailable) {
      return 'Offline mode active (Firebase not configured).';
    }
    final user = currentUser;
    if (user == null) {
      return 'Sign in to restore data from the cloud.';
    }
    if (!await hasConnectivity()) {
      return 'No internet connection available.';
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('safebunk_backups')
        .doc('latest')
        .get();
    if (!doc.exists || doc.data() == null) {
      return 'No cloud backup found for this account yet.';
    }
    await repository.restoreFromBackupJson(doc.data()!);
    final settings = await repository.getAppSettings();
    await repository.saveAppSettings(
      settings.copyWith(lastSyncAt: DateTime.now()),
    );
    return 'Restored latest cloud snapshot to device.';
  }
}
