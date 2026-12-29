import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

final authServiceProvider = ChangeNotifierProvider<AuthService>((ref) {
  return AuthService();
});

final firestoreServiceProvider = ChangeNotifierProvider<FirestoreService>((ref) {
  return FirestoreService();
});
