import '../../models/role.dart';
import '../../models/permission.dart';

class RolePermissions {
  static final Map<VillaRole, List<Permission>> permissions = {

    VillaRole.owner: [
      // Villa management
      Permission.manageMembers,
      Permission.manageRoles,
      Permission.removeMembers,
      Permission.editVillaSettings,
      Permission.deleteVilla,
      Permission.createInvitation,
      Permission.revokeInvitation,

      // Expenses
      Permission.createExpense,
      Permission.editOwnExpense,
      Permission.deleteOwnExpense,
      Permission.approveExpense,
      Permission.voidExpense,

      // Payments
      Permission.recordPayment,
      Permission.editOwnPayment,

      // Viewing
      Permission.viewExpenses,
      Permission.viewPayments,
      Permission.viewBalance,
      Permission.viewHistory,
      Permission.exportLedger,
    ],


    VillaRole.admin: [
      // Villa management
      Permission.manageMembers,
      Permission.manageRoles,
      Permission.removeMembers,
      Permission.editVillaSettings,
      Permission.createInvitation,
      Permission.revokeInvitation,

      // Expenses
      Permission.createExpense,
      Permission.approveExpense,
      Permission.voidExpense,

      // Payments
      Permission.recordPayment,

      // Viewing
      Permission.viewExpenses,
      Permission.viewPayments,
      Permission.viewBalance,
      Permission.viewHistory,
    ],


    VillaRole.accountant: [
      Permission.createInvitation,
      Permission.revokeInvitation,

      // Expenses
      Permission.createExpense,
      Permission.approveExpense,

      // Payments
      Permission.recordPayment,

      // Viewing
      Permission.viewExpenses,
      Permission.viewPayments,
      Permission.viewBalance,
      Permission.viewHistory,
      Permission.exportLedger,
    ],


    VillaRole.member: [
      Permission.createInvitation,
      Permission.revokeInvitation,

      // Expenses
      Permission.createExpense,
      Permission.editOwnExpense,
      Permission.deleteOwnExpense,

      // Payments
      Permission.recordPayment,
      Permission.editOwnPayment,

      // Viewing
      Permission.viewExpenses,
      Permission.viewPayments,
      Permission.viewBalance,
      Permission.viewHistory,
    ],


    VillaRole.viewer: [
      Permission.viewExpenses,
      Permission.viewPayments,
      Permission.viewBalance,
      Permission.viewHistory,
    ],

  };


  static bool hasPermission(
      VillaRole role,
      Permission permission,
      ) {
    return permissions[role]?.contains(permission) ?? false;
  }
}