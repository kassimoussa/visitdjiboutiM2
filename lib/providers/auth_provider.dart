import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/anonymous_user.dart';
import '../core/services/anonymous_auth_service.dart';
import 'services_provider.dart';

/// État d'authentification de l'utilisateur.
class AuthState {
  final bool isLoggedIn;
  final bool isAnonymous;
  final User? currentUser;
  final AnonymousUser? anonymousUser;
  final String? token;

  const AuthState({
    required this.isLoggedIn,
    required this.isAnonymous,
    this.currentUser,
    this.anonymousUser,
    this.token,
  });

  factory AuthState.fromService(AnonymousAuthService service) {
    return AuthState(
      isLoggedIn: service.isLoggedIn,
      isAnonymous: service.isAnonymousUser,
      currentUser: service.currentUser,
      anonymousUser: service.currentAnonymousUser,
      token: service.currentAuthToken,
    );
  }

  AuthState copyWith({
    bool? isLoggedIn,
    bool? isAnonymous,
    User? currentUser,
    AnonymousUser? anonymousUser,
    String? token,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      currentUser: currentUser ?? this.currentUser,
      anonymousUser: anonymousUser ?? this.anonymousUser,
      token: token ?? this.token,
    );
  }
}

/// Notifier gérant l'état d'authentification.
/// Wrape AnonymousAuthService sans le réécrire.
class AuthNotifier extends StateNotifier<AuthState> {
  final AnonymousAuthService _service;

  AuthNotifier(this._service)
      : super(AuthState.fromService(_service));

  /// Recharge l'état depuis le service (après login/logout).
  void refresh() {
    state = AuthState.fromService(_service);
  }

  bool get isLoggedIn => state.isLoggedIn;
  bool get isAnonymous => state.isAnonymous;
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(anonymousAuthServiceProvider));
});
