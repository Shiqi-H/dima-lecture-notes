import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../services/user_repository.dart';

final authServiceProvider = Provider(
  (ref) => AuthService(FirebaseAuth.instance),
);

/// Id of the signed in user, or null.
class UserIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    final auth = ref.watch(authServiceProvider);
    final subscription = auth.userIdChanges.listen((id) => state = id);
    ref.onDispose(subscription.cancel);
    return auth.userId;
  }
}

final userIdProvider = NotifierProvider<UserIdNotifier, String?>(
  UserIdNotifier.new,
);

final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);

/// The data of the signed in user, null if there is none.
final userRepositoryProvider = Provider<UserRepository?>((ref) {
  final userId = ref.watch(userIdProvider);
  if (userId == null) return null;
  return UserRepository(ref.watch(firestoreProvider), userId);
});
