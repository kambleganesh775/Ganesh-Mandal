/// Central catalog of granular permission keys and role presets.
class AppPermissions {
  AppPermissions._();

  static const String viewDashboard = 'can_view_dashboard';
  static const String manageContributors = 'can_manage_contributors';
  static const String recordPayments = 'can_record_payments';
  static const String deleteRecords = 'can_delete_records';
  static const String viewReceipts = 'can_view_receipts';
  static const String manageExpenses = 'can_manage_expenses';
  static const String viewReports = 'can_view_reports';
  static const String manageBudgets = 'can_manage_budgets';
  static const String manageOperations = 'can_manage_operations';
  static const String manageSettings = 'can_manage_settings';
  static const String manageUsers = 'can_manage_users';

  static const List<PermissionDef> all = [
    PermissionDef(viewDashboard, 'आढावा पाहा', 'View dashboard'),
    PermissionDef(manageContributors, 'वर्गणीदार जोडा / बदला', 'Add / edit contributors'),
    PermissionDef(recordPayments, 'वर्गणी भरणा नोंदवा', 'Record / edit payments'),
    PermissionDef(viewReceipts, 'पावत्या पाहा / शेअर करा', 'View / share receipts'),
    PermissionDef(manageExpenses, 'खर्च जोडा / बदला', 'Add / edit expenses'),
    PermissionDef(deleteRecords, 'नोंदी Delete करा', 'Delete records'),
    PermissionDef(viewReports, 'रिपोर्ट / P&L / ताळेबंद', 'View reports & PDFs'),
    PermissionDef(manageBudgets, 'अंदाजपत्रक बदला', 'Manage budgets'),
    PermissionDef(manageOperations, 'कार्यक्रम / कामे / साहित्य', 'Manage events, tasks & inventory'),
    PermissionDef(manageSettings, 'UPI व उत्सव वर्ष सेटिंग्ज', 'Manage UPI & festival year'),
    PermissionDef(manageUsers, 'Users व Permissions (Admin)', 'Manage users & permissions'),
  ];

  static const List<RolePreset> roles = [
    RolePreset('admin', 'अॅडमिन', 'Admin'),
    RolePreset('treasurer', 'खजिनदार', 'Treasurer'),
    RolePreset('collector', 'वर्गणी संकलक', 'Collector'),
    RolePreset('member', 'सदस्य (फक्त पाहणे)', 'Member (view only)'),
  ];

  static Map<String, bool> defaultsForRole(String role) {
    return switch (role) {
      'admin' => {for (final p in all) p.key: true},
      'treasurer' => {
          viewDashboard: true,
          manageContributors: true,
          recordPayments: true,
          viewReceipts: true,
          manageExpenses: true,
          deleteRecords: false,
          viewReports: true,
          manageBudgets: true,
          manageOperations: false,
          manageSettings: false,
          manageUsers: false,
        },
      'collector' => {
          viewDashboard: true,
          manageContributors: true,
          recordPayments: true,
          viewReceipts: true,
          manageExpenses: false,
          deleteRecords: false,
          viewReports: false,
          manageBudgets: false,
          manageOperations: false,
          manageSettings: false,
          manageUsers: false,
        },
      _ => {
          viewDashboard: true,
          manageContributors: false,
          recordPayments: false,
          viewReceipts: false,
          manageExpenses: false,
          deleteRecords: false,
          viewReports: false,
          manageBudgets: false,
          manageOperations: false,
          manageSettings: false,
          manageUsers: false,
        },
    };
  }
}

class PermissionDef {
  const PermissionDef(this.key, this.labelMr, this.labelEn);
  final String key;
  final String labelMr;
  final String labelEn;

  String label({required bool isEnglish}) => isEnglish ? labelEn : labelMr;
}

class RolePreset {
  const RolePreset(this.key, this.labelMr, this.labelEn);
  final String key;
  final String labelMr;
  final String labelEn;

  String label({required bool isEnglish}) => isEnglish ? labelEn : labelMr;
}
