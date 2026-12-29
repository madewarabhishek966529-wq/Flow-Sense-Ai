import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

final authServiceProvider = ChangeNotifierProvider<AuthService>((ref) {
  return AuthService();
});

final firestoreServiceProvider = ChangeNotifierProvider<FirestoreService>((ref) {
  final service = FirestoreService();
  final auth = ref.read(authServiceProvider);
  service.setActiveUser(auth.currentUser?.id);
  ref.listen<AuthService>(authServiceProvider, (_, next) {
    service.setActiveUser(next.currentUser?.id);
  });
  return service;
});
