import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:autitrustapp/chat/e2ee_key_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final E2EEKeyService _keyService = E2EEKeyService();

  Future<void> login(String email, String password, bool rememberme) async {
    emit(AuthLoading());

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = cred.user!.uid;
      final keyBundle = await _keyService.ensureIdentityKeyPair(uid);

      final userRef = _db.collection('users').doc(uid);
      final doc = await userRef.get();
      final data = doc.data();

      if (data == null) {
        await userRef.set({
          'email': email.trim().toLowerCase(),
          'role': 'parent',
          'publicKeyBase64': keyBundle.publicKeyBase64,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        final remotePublicKey = (data['publicKeyBase64'] ?? '').toString();

        if (remotePublicKey.isEmpty ||
            remotePublicKey != keyBundle.publicKeyBase64) {
          await userRef.set({
            'publicKeyBase64': keyBundle.publicKeyBase64,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }

      final refreshedDoc = await userRef.get();
      final refreshedData = refreshedDoc.data();
      final role = (refreshedData?['role'] ?? 'parent').toString();

      emit(AuthSuccess("Login successful", role: role));
    } on FirebaseAuthException catch (e) {
      emit(AuthFailure(_friendlyError(e)));
    } catch (e, st) {
      print('LOGIN ERROR: $e');
      print(st);
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> signup(String fullName, String email, String password) async {
    emit(AuthLoading());

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = cred.user!.uid;
      final keyBundle = await _keyService.ensureIdentityKeyPair(uid);

      await _db.collection('users').doc(uid).set({
        'name': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'role': 'parent',
        'publicKeyBase64': keyBundle.publicKeyBase64,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      emit(SignupSuccess(uid));
    } on FirebaseAuthException catch (e) {
      emit(AuthFailure(_friendlyError(e)));
    } catch (e, st) {
      print('SIGNUP ERROR: $e');
      print(st);
      emit(AuthFailure(e.toString()));
    }
  }

  Future<String?> getCurrentUserRole() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        return null;
      }

      final uid = user.uid;
      final keyBundle = await _keyService.ensureIdentityKeyPair(uid);

      final userRef = _db.collection('users').doc(uid);
      final doc = await userRef.get();
      final data = doc.data();

      if (data == null) {
        await userRef.set({
          'email': user.email?.toLowerCase() ?? '',
          'role': 'parent',
          'publicKeyBase64': keyBundle.publicKeyBase64,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return 'parent';
      }

      final remotePublicKey = (data['publicKeyBase64'] ?? '').toString();

      if (remotePublicKey.isEmpty ||
          remotePublicKey != keyBundle.publicKeyBase64) {
        await userRef.set({
          'publicKeyBase64': keyBundle.publicKeyBase64,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      final refreshedDoc = await userRef.get();
      final refreshedData = refreshedDoc.data();

      return (refreshedData?['role'] ?? 'parent').toString();
    } catch (e, st) {
      print('GET CURRENT USER ROLE ERROR: $e');
      print(st);
      return null;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    emit(AuthInitial());
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return "Invalid email format";

      case 'user-not-found':
      case 'invalid-credential':
        return "No account found with these credentials";

      case 'wrong-password':
        return "Incorrect password";

      case 'email-already-in-use':
        return "Email already registered";

      case 'weak-password':
        return "Password is too weak (min 6 chars)";

      case 'too-many-requests':
        return "Too many attempts. Try again later.";

      default:
        return e.message ?? "Authentication failed";
    }
  }
}