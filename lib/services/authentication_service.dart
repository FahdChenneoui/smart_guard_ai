// lib/services/authentication_service.dart
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'cloudinary_service.dart';

class AppUser {
  final String uid;
  final String email;
  final String name;
  final String? photoUrl;
  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.email,
    required this.name,
    this.photoUrl,
    required this.createdAt,
  });

  factory AppUser.fromFirebase(User user,
      {String? photoUrl, DateTime? createdAt}) {
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? 'User',
      photoUrl: photoUrl ?? user.photoURL,
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  factory AppUser.fromFirestore(Map<String, dynamic> data) {
    return AppUser(
      uid: data['uid'] ?? '',
      email: data['email'] ?? '',
      name: data['name'] ?? 'User',
      photoUrl: data['photoUrl'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.now(),
    };
  }
}

class AuthenticationService extends ChangeNotifier {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CloudinaryService _cloudinaryService = CloudinaryService();

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _firebaseAuth.currentUser != null;

  AuthenticationService() {
    _firebaseAuth.authStateChanges().listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        await _loadUserData(firebaseUser.uid);
      } else {
        _user = null;
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _user = AppUser.fromFirestore(doc.data()!);
      } else {
        final firebaseUser = _firebaseAuth.currentUser;
        if (firebaseUser != null) {
          _user = AppUser.fromFirebase(firebaseUser);
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    File? profileImage,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      // Create user account
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      String? photoUrl;

      // Upload profile image if provided
      if (profileImage != null) {
        photoUrl = await _cloudinaryService.uploadImage(
          profileImage,
          userId: credential.user!.uid,
        );
      }

      // Update Firebase Auth profile
      await credential.user?.updateDisplayName(name.trim());
      if (photoUrl != null) {
        await credential.user?.updatePhotoURL(photoUrl);
      }
      await credential.user?.reload();

      // Save user data to Firestore
      final appUser = AppUser(
        uid: credential.user!.uid,
        email: email.trim(),
        name: name.trim(),
        photoUrl: photoUrl,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(appUser.uid)
          .set(appUser.toFirestore());

      _user = appUser;
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(e.message ?? 'Registration failed');
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(e.message ?? 'Sign in failed');
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateProfile({
    String? name,
    File? profileImage,
  }) async {
    try {
      _setLoading(true);
      _setError(null);

      final currentUser = _firebaseAuth.currentUser;
      if (currentUser == null) {
        _setError('No user logged in');
        _setLoading(false);
        return false;
      }

      String? photoUrl = _user?.photoUrl;

      // Upload new profile image if provided
      if (profileImage != null) {
        photoUrl = await _cloudinaryService.uploadImage(
          profileImage,
          userId: currentUser.uid,
        );
      }

      // Update Firebase Auth profile
      if (name != null) {
        await currentUser.updateDisplayName(name.trim());
      }
      if (photoUrl != null && photoUrl != _user?.photoUrl) {
        await currentUser.updatePhotoURL(photoUrl);
      }
      await currentUser.reload();

      // Update Firestore
      final updates = <String, dynamic>{
        'updatedAt': Timestamp.now(),
      };
      if (name != null) updates['name'] = name.trim();
      if (photoUrl != null) updates['photoUrl'] = photoUrl;

      await _firestore.collection('users').doc(currentUser.uid).update(updates);

      // Update local user
      _user = AppUser(
        uid: currentUser.uid,
        email: _user!.email,
        name: name ?? _user!.name,
        photoUrl: photoUrl,
        createdAt: _user!.createdAt,
      );

      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to update profile');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _setError(null);

      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(e.message ?? 'Failed to send reset email');
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
