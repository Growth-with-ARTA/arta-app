/// What is kept on the device; the names are those of the API.
enum RowType {
  account('accounts'),
  category('categories'),
  recurring('recurring'),
  // After what it points at: LocalStore offers rows again in this order.
  transaction('transactions'),
  budget('budgets'),
  wish('wishes'),
  goal('goals'),
  goalEntry('goal-entries');

  const RowType(this.path);

  /// The endpoint.
  final String path;

  /// The list in the answer of /sync.
  String get list => path.replaceAll('-', '_');
}

/// Why the server did not take a change. Both wait for the user.
enum Problem {
  /// Someone changed the row in the meantime (409).
  conflict,

  /// The content was refused (422 and the like).
  rejected,
}

/// The single values that are kept beside the rows.
enum FactName {
  cursor,
  me,
  syncedAt,
  overview,
  health,
  benchmark,
  ladder,
  allocation,
  spending,
  splitDeclined,
  sidebar,
  reminders,
  dailyReminder,

  /// The day on which the last salary led to the question to put some aside.
  paydayAsked,

  /// Where the eye that hides amounts is: "0.200" at the edge, a fifth up, or
  /// "0.500,0.200" floating halfway.
  eye,
}
