/// User roles in the CountyPay system
enum UserRole {
  revenueOfficer,
  supervisor,
  chiefFinancer;

  /// Parse a role string into a [UserRole].
  ///
  /// Accepted values:
  /// - 'officer' → [revenueOfficer]
  /// - 'supervisor' → [supervisor]
  /// - 'cfo' | 'chiefFinancer' | 'chief_financer' → [chiefFinancer]
  factory UserRole.fromString(String s) {
    switch (s) {
      case 'officer':
        return UserRole.revenueOfficer;
      case 'supervisor':
        return UserRole.supervisor;
      case 'cfo':
      case 'chiefFinancer':
      case 'chief_financer':
        return UserRole.chiefFinancer;
      default:
        throw ArgumentError.value(s, 'role', 'Unknown UserRole');
    }
  }

  /// JSON / Firestore serialisation value.
  String toJson() {
    switch (this) {
      case UserRole.revenueOfficer:
        return 'officer';
      case UserRole.supervisor:
        return 'supervisor';
      case UserRole.chiefFinancer:
        return 'cfo';
    }
  }

  /// Human-readable label shown in the UI.
  String get displayName {
    switch (this) {
      case UserRole.revenueOfficer:
        return 'Revenue Officer';
      case UserRole.supervisor:
        return 'Supervisor';
      case UserRole.chiefFinancer:
        return 'Chief Financer';
    }
  }

  /// Whether the role may approve or reject transactions.
  bool get canApproveTransactions =>
      this == UserRole.supervisor || this == UserRole.chiefFinancer;

  /// Whether the role may view all officers in the county.
  bool get canViewAllOfficers =>
      this == UserRole.supervisor || this == UserRole.chiefFinancer;

  /// Whether the role may export financial reports.
  bool get canExportReports => this == UserRole.chiefFinancer;

  /// Whether the role may manage revenue categories.
  bool get canManageCategories => this == UserRole.chiefFinancer;
}
