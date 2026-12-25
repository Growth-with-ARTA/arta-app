import 'package:arta/core/sync/local_row.dart';
import 'package:arta/features/accounts/data/account.dart';
import 'package:arta/features/categories/data/category.dart';
import 'package:arta/features/transactions/data/transaction.dart';
import 'package:arta/features/transactions/state/transaction_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes.dart';

TransactionDraft _draft(
  TransactionType type, {
  int amount = 100000,
  int fee = 0,
  bool feeInside = false,
  String? from = 'a',
  String? to,
  String? category,
}) => TransactionDraft(
  type: type,
  amount: amount,
  fee: fee,
  feeInside: feeInside,
  accountId: from,
  toAccountId: to,
  categoryId: category,
  at: DateTime(2026, 12, 24, 9),
  merchant: ' Toko ',
);

void main() {
  setUpAll(() => initializeDateFormatting('id'));

  test('a fee inside the amount leaves less to arrive', () {
    final on = _draft(TransactionType.transfer, fee: 2500, to: 'b');
    final inside = _draft(
      TransactionType.transfer,
      fee: 2500,
      feeInside: true,
      to: 'b',
    );
    expect((on.net, on.feeAmount), (100000, 2500));
    expect((inside.net, inside.feeAmount), (97500, 2500));
    expect(inside.isComplete(const []), isTrue);

    final tooMuch = _draft(
      TransactionType.transfer,
      amount: 2500,
      fee: 2500,
      feeInside: true,
      to: 'b',
    );
    expect(tooMuch.feeError, isNotNull);
    expect(tooMuch.isComplete(const []), isFalse);
  });

  test('without the form, nothing goes in that the form would refuse', () {
    LocalRow row(String id, Map<String, Object?> data) =>
        LocalRow(id: id, data: data, server: data, mark: SyncMark.synced);
    Account wallet(String from, {bool archived = false}) => Account(
      row('a', {
        'name': 'GoPay',
        'kind': 'ewallet',
        'role': 'daily',
        'opening_balance': 0,
        'opening_date': from,
        'archived': archived,
      }),
    );
    final categories = [
      Category(row('m', {'name': 'Makan & Minum', 'type': 'expense'})),
    ];
    final spent = _draft(TransactionType.expense, category: 'm');
    expect(spent.isReady([wallet('2026-12-24')], categories), isTrue);
    expect(spent.isReady([wallet('2026-12-25')], categories), isFalse);
    expect(
      spent.isReady([wallet('2026-12-01', archived: true)], categories),
      isFalse,
    );
    expect(spent.isReady([wallet('2026-12-01')], const []), isFalse);
  });

  test('only a transfer can have the fee inside, and income has none', () {
    final spent = _draft(
      TransactionType.expense,
      fee: 2500,
      feeInside: true,
      category: 'c',
    );
    expect((spent.net, spent.feeAmount), (100000, 2500));
    final earned = _draft(TransactionType.income, fee: 2500, category: 'c');
    expect(earned.feeAmount, 0);
  });

  test('says what is missing', () {
    expect(_draft(TransactionType.expense, amount: 0).amountError, isNotNull);
    expect(_draft(TransactionType.expense).categoryError, isNotNull);
    expect(_draft(TransactionType.transfer).categoryError, isNull);
    expect(_draft(TransactionType.transfer).walletError, contains('tujuan'));
    expect(
      _draft(TransactionType.transfer, to: 'a').walletError,
      contains('sama'),
    );
    expect(_draft(TransactionType.expense, from: null).walletError, isNotNull);
  });

  test('may be older than the wallet when the balance stays', () {
    TransactionDraft old({required bool skip}) => TransactionDraft(
      type: TransactionType.expense,
      amount: 1000,
      accountId: 'a',
      categoryId: 'm',
      at: DateTime(2020),
      skipBalance: skip,
    );
    final data = walletJson('a', 'BRI');
    final wallets = [
      Account(
        LocalRow(id: 'a', data: data, server: data, mark: SyncMark.synced),
      ),
    ];
    expect(old(skip: false).dateError(wallets), contains('Saldo tetap'));
    expect(old(skip: true).isComplete(wallets), isTrue);
    expect(
      old(skip: true).fields(isNew: true),
      containsPair('skip_balance', true),
    );
  });

  test('sends a transfer without what only a purchase has', () {
    final fields = _draft(
      TransactionType.transfer,
      to: 'b',
      category: 'c',
    ).fields(isNew: false);
    expect(fields, containsPair('to_account_id', 'b'));
    expect(fields, containsPair('merchant', ''));
    expect(fields.keys, isNot(contains('category_id')));
    expect(fields.keys, isNot(contains('type')));
    expect(
      _draft(TransactionType.expense, category: 'c').fields(isNew: true),
      allOf(containsPair('type', 'expense'), containsPair('merchant', 'Toko')),
    );
  });
}
