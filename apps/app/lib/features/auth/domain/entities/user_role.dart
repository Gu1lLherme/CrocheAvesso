/// Perfis do sistema. `visitor` = sem login.
enum UserRole {
  visitor,
  customer,
  staff,
  admin;

  static UserRole fromClaim(Object? claim) => switch (claim) {
        'admin' => admin,
        'staff' => staff,
        'customer' => customer,
        _ => customer,
      };

  String get label => switch (this) {
        visitor => 'visitante',
        customer => 'cliente',
        staff => 'equipe',
        admin => 'administrador',
      };

  bool get isSignedIn => this != visitor;
  bool get canAccessBackoffice => this == staff || this == admin;
  bool get canManageCatalog => this == admin;
}
