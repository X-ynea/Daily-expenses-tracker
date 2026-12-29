import 'package:material_ui/material_ui.dart';

import 'expense_repository.dart';

/// Supprime une dépense et propose « Annuler » quelques secondes.
Future<void> deleteExpenseWithUndo(
  ScaffoldMessengerState messenger,
  ExpenseRepository repo,
  int expenseId,
) async {
  final removed = await repo.deleteExpense(expenseId);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // Avec un bouton, un message reste affiché par défaut : on le fait
        // partir tout seul.
        persist: false,
        duration: const Duration(seconds: 4),
        content: Text(
          '« ${removed.reason.isEmpty ? 'Sans raison' : removed.reason} » '
          'supprimée',
        ),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () => repo.restoreExpense(removed),
        ),
      ),
    );
}
