enum Permission {

  // Villa management
  manageMembers,
  manageRoles,
  removeMembers,
  editVillaSettings,
  deleteVilla,

  // Expenses
  createExpense,
  editOwnExpense,
  deleteOwnExpense,
  approveExpense,
  voidExpense,

  // Payments
  recordPayment,
  editOwnPayment,

  // Viewing
  viewExpenses,
  viewPayments,
  viewBalance,
  viewHistory,
  exportLedger,
}