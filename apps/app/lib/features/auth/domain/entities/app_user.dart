import 'package:equatable/equatable.dart';

import 'user_role.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.displayName,
  });

  final String uid;
  final String email;
  final String? displayName;
  final UserRole role;

  @override
  List<Object?> get props => [uid, email, displayName, role];
}
