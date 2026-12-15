import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_field.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_form_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_labels.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/services/transfer_preview.dart';
import 'package:finanace_tracker/features/transactions/presentation/transfer_balances.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds a transaction, or edits the one with [transactionId].
class TransactionFormScreen extends StatelessWidget {
  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.incomeSourceId,
  }) : fromAccountId = null,
       _isTransfer = false;

  /// Adds a transfer between accounts.
  const TransactionFormScreen.transfer({super.key, this.fromAccountId})
    : transactionId = null,
      incomeSourceId = null,
      _isTransfer = true;

  final String? transactionId;

  /// Fills in a new income from this source.
  final String? incomeSourceId;

  /// The account to start with.
  final String? fromAccountId;
  final bool _isTransfer;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: transactionId != null
          ? 'Edit transaction'
          : _isTransfer
          ? 'Transfer money'
          : 'Add transaction',
      actions: [
        if (_isTransfer)
          IconButton(
            tooltip: 'Transfer history',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => const TransfersRoute().push<void>(context),
          ),
      ],
      body: BlocProvider<TransactionFormCubit>(
        create: (_) => getIt<TransactionFormCubit>(param1: transactionId),
        child: LoadView<TransactionFormCubit, TransactionFormData>(
          builder: (context, data) => data.accounts.isEmpty
              ? const NoAccountView()
              : _TransactionForm(
                  data: data,
                  isTransfer: _isTransfer,
                  initialAccountId: fromAccountId,
                  initialSourceId: incomeSourceId,
                ),
        ),
      ),
    );
  }
}

class _TransactionForm extends StatefulWidget {
  const _TransactionForm({
    required this.data,
    required this.isTransfer,
    required this.initialAccountId,
    required this.initialSourceId,
  });

  final TransactionFormData data;
  final bool isTransfer;
  final String? initialAccountId;
  final String? initialSourceId;

  @override
  State<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<_TransactionForm> {
  /// Stands for "None" in the list of income sources.
  static const _noSource = '';

  late final FinanceTransaction? _original = widget.data.entry?.transaction;
  late final IncomeSource? _initialSource = _findSource(widget.initialSourceId);
  late final _amount = TextEditingController(
    text: switch (_original?.amountMinor ??
        _initialSource?.defaultAmountMinor) {
      final amount? => MoneyParser.format(amount),
      null => null,
    },
  );
  late final _title = TextEditingController(
    text: _original?.description ?? _initialSource?.name,
  );
  late final _note = TextEditingController(text: _original?.notes);
  late TransactionType _type =
      _original?.type ??
      (widget.isTransfer
          ? TransactionType.transfer
          : _initialSource != null
          ? TransactionType.income
          : TransactionType.expense);
  late String? _categoryId =
      _original?.categoryId ?? _initialSource?.type.categoryId;
  late String? _sourceId = _original?.incomeSourceId ?? _initialSource?.id;
  late String? _memberId = _original?.memberId ?? _initialSource?.memberId;
  late String? _accountId =
      _original?.accountId ??
      widget.initialAccountId ??
      _initialSource?.accountId;
  late String? _toAccountId = widget.data.entry?.toAccountId;
  late CalendarDate _date = _original?.date ?? CalendarDate.today();

  /// Counts up to rebuild the account fields with swapped values.
  int _swaps = 0;

  /// Counts up to rebuild the member field after an income source chose one.
  int _suggestedMembers = 0;

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  IncomeSource? _findSource(String? id) =>
      widget.data.sources.where((source) => source.id == id).firstOrNull;

  /// The only account is chosen already.
  String? get _selectedAccountId {
    final accounts = widget.data.accounts;
    return _accountId ?? (accounts.length == 1 ? accounts.single.id : null);
  }

  /// A transfer is stored differently, and a scheduled payment has a fixed
  /// type, so those cannot turn into something else.
  List<TransactionType> get _availableTypes {
    final original = _original;
    if (original == null) {
      return widget.isTransfer
          ? const [TransactionType.transfer]
          : const [
              TransactionType.income,
              TransactionType.expense,
              TransactionType.transfer,
            ];
    }
    if (original.type == TransactionType.transfer ||
        original.scheduleOccurrenceId != null) {
      return [original.type];
    }
    return const [TransactionType.income, TransactionType.expense];
  }

  AccountBalance? _findBalance(String? accountId) => widget.data.balances
      .where((item) => item.account.id == accountId)
      .firstOrNull;

  void _swapAccounts() => setState(() {
    final from = _selectedAccountId;
    _accountId = _toAccountId;
    _toAccountId = from;
    _swaps++;
  });

  String? _checkToAccount(String id) {
    if (id == _selectedAccountId) return 'Choose a different account';
    final from = _findBalance(_selectedAccountId)?.account;
    if (from != null &&
        from.currencyCode != _findBalance(id)?.account.currencyCode) {
      return 'Choose an account in ${from.currencyCode}';
    }
    return null;
  }

  /// Empty until the form describes a possible transfer.
  List<BalanceChange> get _balanceChanges {
    final from = _selectedAccountId;
    final to = _toAccountId;
    final amountMinor = MoneyParser.tryParse(_amount.text) ?? 0;
    if (from == null ||
        to == null ||
        amountMinor == 0 ||
        _checkToAccount(to) != null) {
      return const [];
    }
    return previewTransfer(
      balances: widget.data.balances,
      fromAccountId: from,
      toAccountId: to,
      amountMinor: amountMinor,
      original: widget.data.entry,
    );
  }

  Future<Result<Object?>> _save() {
    final cubit = context.read<TransactionFormCubit>();
    final amountMinor = MoneyParser.tryParse(_amount.text)!;

    if (_type == TransactionType.transfer) {
      return cubit.saveTransfer(
        TransferDraft(
          fromAccountId: _selectedAccountId!,
          toAccountId: _toAccountId!,
          amountMinor: amountMinor,
          date: _date,
          description: _title.text.trim().isEmpty ? 'Transfer' : _title.text,
          notes: _note.text,
        ),
        _original?.transferGroupId,
      );
    }
    return cubit.save(
      TransactionDraft(
        type: _type,
        accountId: _selectedAccountId!,
        categoryId: _categoryId!,
        amountMinor: amountMinor,
        description: _title.text,
        date: _date,
        incomeSourceId: _type == TransactionType.income ? _sourceId : null,
        memberId: _memberId,
        notes: _note.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _original == null;
    final isTransfer = _type == TransactionType.transfer;
    final types = _availableTypes;
    final today = CalendarDate.today();
    final categories = {
      for (final category in widget.data.categories)
        if (category.type.code == _type.code) category.id: category,
    };

    String? balanceText(String? accountId) => switch (_findBalance(accountId)) {
      (:final account, :final balanceMinor) when isTransfer =>
        'Balance ${context.money(balanceMinor, currencyCode: account.currencyCode)}',
      _ => null,
    };

    return AppForm(
      submitText: isNew ? 'Add ${_type.label.toLowerCase()}' : 'Save changes',
      successMessage: isNew ? '${_type.label} added' : 'Changes saved',
      onSubmit: _save,
      children: [
        if (types.length > 1)
          SegmentedButton<TransactionType>(
            showSelectedIcon: false,
            segments: [
              for (final type in types)
                ButtonSegment(value: type, label: Text(type.label)),
            ],
            selected: {_type},
            onSelectionChanged: (value) => setState(() {
              _type = value.first;
              _categoryId = null;
            }),
          ),
        AmountField(controller: _amount),
        NameField(
          label: isTransfer ? 'Title (optional)' : 'Title',
          controller: _title,
          isRequired: !isTransfer,
        ),
        if (!isTransfer)
          ChoiceField(
            // A new key resets the choice when the type changes.
            key: ValueKey(_type),
            label: 'Category',
            icon: Icons.category_outlined,
            initialValue: _categoryId,
            options: categories.keys.toList(),
            labelOf: (id) => categories[id]!.name,
            iconOf: (id) => iconForKey(categories[id]!.icon),
            onChanged: (id) => setState(() => _categoryId = id),
          ),
        if (_type == TransactionType.income && widget.data.sources.isNotEmpty)
          ChoiceField(
            label: 'Income source',
            icon: Icons.work_outline_rounded,
            initialValue: _sourceId ?? _noSource,
            options: [
              _noSource,
              for (final source in widget.data.sources) source.id,
            ],
            labelOf: (id) => _findSource(id)?.name ?? 'None',
            onChanged: (id) => setState(() {
              _sourceId = id == _noSource ? null : id;
              _categoryId ??= _findSource(id)?.type.categoryId;
              if (_findSource(id) case final source?) {
                _memberId = source.memberId;
                _suggestedMembers++;
              }
            }),
          ),
        if (!isTransfer && widget.data.members.isNotEmpty)
          MemberField(
            key: ValueKey('member $_suggestedMembers'),
            label: _type == TransactionType.income
                ? 'Whose income'
                : 'Whose expense',
            members: widget.data.members,
            value: _memberId,
            onChanged: (id) => _memberId = id,
          ),
        AccountField(
          key: ValueKey('from $_swaps'),
          helperText: balanceText(_selectedAccountId),
          accounts: widget.data.accounts,
          label: isTransfer ? 'From account' : 'Account',
          value: _selectedAccountId,
          onChanged: (id) => setState(() => _accountId = id),
        ),
        if (isTransfer)
          AccountField(
            key: ValueKey('to $_swaps'),
            helperText: widget.data.accounts.length == 1
                ? 'Add a second account to transfer to.'
                : balanceText(_toAccountId),
            accounts: widget.data.accounts,
            label: 'To account',
            icon: Icons.login_rounded,
            value: _toAccountId,
            onChanged: (id) => setState(() => _toAccountId = id),
            validator: _checkToAccount,
          ),
        Wrap(
          children: [
            if (isTransfer)
              TextButton.icon(
                onPressed: _selectedAccountId == null || _toAccountId == null
                    ? null
                    : _swapAccounts,
                icon: const Icon(Icons.swap_vert_rounded),
                label: const Text('Swap accounts'),
              ),
            if (isNew)
              TextButton.icon(
                onPressed: () => const AddAccountRoute().push<void>(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add account'),
              ),
            if (!isTransfer)
              TextButton.icon(
                onPressed: () => AddCategoryRoute(
                  type: _type == TransactionType.income
                      ? CategoryType.income
                      : CategoryType.expense,
                ).push<void>(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add category'),
              ),
            if (!isTransfer)
              TextButton.icon(
                onPressed: () => const AddMemberRoute().push<void>(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add family member'),
              ),
          ],
        ),
        DateField(
          label: 'Date',
          initialDate: _date.toDateTime(),
          // Money that has not moved yet belongs to the schedules.
          lastDate: (_date > today ? _date : today).toDateTime(),
          onChanged: (date) => _date = CalendarDate.fromDateTime(date),
        ),
        NoteField(controller: _note),
        if (isTransfer)
          ListenableBuilder(
            listenable: _amount,
            builder: (_, _) => switch (_balanceChanges) {
              [] => const SizedBox.shrink(),
              final changes => TransferBalances(changes: changes),
            },
          ),
      ],
    );
  }
}
