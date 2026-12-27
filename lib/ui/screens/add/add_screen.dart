import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/categories.dart' show useCaseRefProvider;
import '../../../application/default_account.dart';
import '../../../application/entry.dart';
import '../../../application/labels.dart';
import '../../../application/providers.dart';
import '../../../application/scheduled.dart';
import '../../../application/sharing.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/labels/label_suggestions.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/joint_people.dart';
import '../../../domain/model/scheduled_payment.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/model/transaction_source.dart';
import '../../../domain/money.dart';
import '../../../domain/recurrence/recurrence.dart';
import '../../../domain/recurrence/shift.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_picker_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_grid.dart';
import '../../widgets/done_by.dart';
import '../../widgets/new_category_sheet.dart';
import '../../widgets/operation_dialogs.dart';
import 'bank_card.dart';
import 'repeat_sheet.dart';
import 'repeat_summary_logic.dart';
import 'shift_sheet.dart';

enum _EntryType { expense, income, transfer }

/// "Nouvelle opération": expense, income or transfer entry.
class AddScreen extends ConsumerStatefulWidget {
  const AddScreen({
    super.key,
    this.startAsTransfer = false,
    this.startRepeating = false,
    this.accountId,
    this.editing,
    this.editingScheduled,
  });

  /// The transaction being edited; null when adding a new one.
  final Transaction? editing;

  /// The scheduled payment being edited; null otherwise.
  final ScheduledPayment? editingScheduled;

  /// Opens with Répétition set to "Chaque mois" (adding a scheduled payment).
  final bool startRepeating;

  /// Preselected account.
  final String? accountId;

  /// Opens in transfer mode (Depuis / Vers).
  final bool startAsTransfer;

  @override
  ConsumerState<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends ConsumerState<AddScreen> {
  late _EntryType _type = switch (widget.editing) {
    final t? when t.transferId != null => _EntryType.transfer,
    final t? => t.amount.cents >= 0 ? _EntryType.income : _EntryType.expense,
    null => switch (widget.editingScheduled) {
      final s? when s.kind == ScheduledPaymentKind.transfer =>
        _EntryType.transfer,
      final s? => s.amount.cents >= 0 ? _EntryType.income : _EntryType.expense,
      null => widget.startAsTransfer ? _EntryType.transfer : _EntryType.expense,
    },
  };

  /// The amount being edited, of a transaction or a scheduled payment.
  Money? get _editedAmount =>
      widget.editing?.amount ?? widget.editingScheduled?.amount;
  final _amountController = TextEditingController();
  final _amountFocus = FocusNode();
  final _labelController = TextEditingController();
  bool _labelReady = false;

  /// Editing and not yet touched: the field shows the formatted amount
  /// (`−4,20 €`); focusing it swaps in the plain number to retype.
  late bool _pristine = _editedAmount != null;
  bool _shown = false;
  late String? _categoryId =
      widget.editing?.categoryId ?? widget.editingScheduled?.categoryId;
  late String? _accountId =
      widget.editing?.accountId ??
      widget.editingScheduled?.accountId ??
      widget.accountId;
  late String? _toAccountId = widget.editingScheduled?.toAccountId;
  bool _saving = false;

  /// The person picked in « Fait par »; null until one is touched.
  String? _personId;

  /// The joint account « Fait par » is about: the source one, else the
  /// destination of a transfer; null when neither is joint.
  Account? _jointAccount(Account? account, Account? toAccount) => [
    account,
    if (_type == _EntryType.transfer) toAccount,
  ].nonNulls.where((a) => a.kind == AccountKind.joint).firstOrNull;

  /// The person shown as selected and saved: « Moi » is preselected on a new
  /// entry only, an existing one is never guessed.
  String? _person(Account? joint) {
    final original =
        widget.editing?.personId ?? widget.editingScheduled?.personId;
    final isNew = widget.editing == null && widget.editingScheduled == null;
    if (joint == null) return original;
    final persons = jointPeopleOf(joint);
    final picked = _personId;
    if (persons.people.any((p) => p.id == picked)) return picked;
    return isNew ? persons.me : original;
  }

  /// The amount of a bank-sourced entry cannot be changed.
  bool get _fixedByBank =>
      !_unlocked &&
      widget.editing != null &&
      widget.editing!.source != TransactionSource.manual &&
      widget.editing!.source != TransactionSource.imported;

  /// Whether the edited transfer has no other account here: it is on the
  /// other phone.
  late bool _lone =
      widget.editingScheduled?.kind == ScheduledPaymentKind.transfer &&
      widget.editingScheduled?.toAccountId == null;

  /// A lone transfer of the account shared right now: its amount, date and
  /// deletion belong to the other phone. Locked until the share is known.
  bool get _locked {
    if (!_lone) return false;
    return lockedByShare(
      ref.read(sharingStateProvider).value,
      widget.editing?.accountId ?? widget.editingScheduled?.accountId,
    );
  }

  /// The user chose to edit a bank-validated entry anyway.
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _amountFocus.addListener(_onAmountFocus);
    ref.listenManual(categoriesProvider, (_, _) => _prefillLabel());
    final transferId = widget.editing?.transferId;
    if (transferId != null) _loadOtherMovement(transferId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prefillLabel();
    final edited = _editedAmount;
    if (edited != null && !_shown) {
      _shown = true;
      final locale = Localizations.localeOf(context).languageCode;
      _amountController.text = _displayAmount(
        _sign,
        edited.cents.abs(),
        locale,
      );
    }
  }

  @override
  void dispose() {
    _amountFocus.dispose();
    _amountController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  /// Editing: the field shows the label unless it is just the category name
  /// (or `Virement` for a transfer), in which case it follows the category.
  void _prefillLabel() {
    if (_labelReady) return;
    final label = widget.editing?.label ?? widget.editingScheduled?.label;
    if (label == null) {
      _labelReady = true;
      return;
    }
    final String? defaultName;
    if (_type == _EntryType.transfer) {
      defaultName = AppLocalizations.of(context).transferLabel;
    } else {
      final categories = ref.read(categoriesProvider).value;
      if (categories == null) return;
      defaultName = categories
          .where((c) => c.id == _categoryId)
          .map((c) => c.name)
          .firstOrNull;
    }
    _labelReady = true;
    if (defaultName == null ||
        label.toLowerCase() != defaultName.toLowerCase()) {
      _labelController.text = label;
    }
  }

  String get _sign => switch (_type) {
    _EntryType.expense => '−',
    _EntryType.income => '+',
    _EntryType.transfer => '',
  };

  void _onAmountFocus() {
    if (!_amountFocus.hasFocus || !_pristine || _fixedByBank || _locked) {
      return;
    }
    final cents = _editedAmount!.cents.abs();
    setState(() {
      _pristine = false;
      _amountController.value = TextEditingValue(
        text: formatEuroInput(cents),
        selection: TextSelection(
          baseOffset: 0,
          extentOffset: formatEuroInput(cents).length,
        ),
      );
    });
  }

  int? get _cents => _pristine
      ? _editedAmount!.cents.abs()
      : parseEuroCents(_amountController.text);

  Future<void> _loadOtherMovement(String transferId) async {
    final movements = await ref
        .read(transactionRepositoryProvider)
        .getByTransferId(transferId);
    if (!mounted) return;
    final editing = widget.editing!;
    final out = movements.where((m) => m.amount.cents < 0).firstOrNull;
    final into = movements.where((m) => m.amount.cents >= 0).firstOrNull;
    setState(() {
      _lone = movements.length == 1;
      _accountId = out?.accountId ?? editing.accountId;
      _toAccountId = into?.accountId;
    });
  }

  late DateTime _date =
      widget.editing?.date ??
      widget.editingScheduled?.recurrence.start ??
      _today;

  late Recurrence? _repeat =
      widget.editingScheduled?.recurrence ??
      (widget.startRepeating
          ? RecurrencePreset.monthly.toRecurrence(start: _date)
          : null);

  /// A lone transfer takes a category too, of the direction of its movement.
  CategoryType get _categoryType =>
      _type == _EntryType.income || (_lone && (_editedAmount?.cents ?? -1) >= 0)
      ? CategoryType.income
      : CategoryType.expense;

  List<Category> _categories() =>
      (ref.watch(categoriesProvider).value ?? const <Category>[])
          .where((c) => c.type == _categoryType && !c.archived)
          .toList();

  Account? _pick(List<Account> accounts, String? id, {String? excluding}) {
    final candidates = accounts.where((a) => a.id != excluding).toList();
    for (final a in candidates) {
      if (a.id == id) return a;
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  Future<void> _chooseAccount({
    required List<Account> accounts,
    required String? selectedId,
    required ValueChanged<String> onChosen,
  }) async {
    final id = await showAccountPickerSheet(
      context,
      accounts: accounts,
      selectedId: selectedId,
    );
    if (id != null) onChosen(id);
  }

  DateTime get _today {
    final now = ref.read(clockProvider).now();
    return DateTime(now.year, now.month, now.day);
  }

  /// A new entry dated after today is programmed, not recorded.
  bool get _isFuture =>
      widget.editing == null &&
      widget.editingScheduled == null &&
      _date.isAfter(_today);

  Future<void> _chooseDate() async {
    final today = _today;
    final lastDate = widget.editing == null
        ? DateTime(today.year + 1, 12, 31)
        : today;
    final chosen = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(lastDate) ? lastDate : _date,
      firstDate: DateTime(2000),
      lastDate: lastDate,
    );
    if (chosen == null || !mounted) return;
    final date = DateTime(chosen.year, chosen.month, chosen.day);
    setState(() {
      _date = date;
      final repeat = _repeat;
      if (repeat != null) {
        _repeat = Recurrence(
          start: date,
          interval: repeat.interval,
          end: repeat.end,
        );
      }
    });
  }

  ShiftScope _shiftScope = ShiftScope.one;
  DateTime? _shiftTo;
  bool _repeatEdited = false;

  /// The date the sheet moves the next due date to, when it differs.
  DateTime? get _pendingShiftTo {
    final edit = widget.editingScheduled;
    final to = _shiftTo;
    return edit == null || to == null || to == edit.nextDue ? null : to;
  }

  Future<void> _chooseShift() async {
    final edit = widget.editingScheduled;
    if (edit == null) return;
    final today = _today;
    final chosen = await showShiftSheet(
      context,
      payment: edit,
      today: today,
      scope: _shiftScope,
      selected: _shiftTo ?? edit.nextDue ?? today,
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _shiftScope = chosen.scope;
      _shiftTo = chosen.to;
    });
  }

  /// [base] with the chosen shift applied, or [base] itself.
  ScheduledPayment _withShift(ScheduledPayment base) {
    final to = _pendingShiftTo;
    if (to == null) return base;
    return shiftScheduledPayment(
      base,
      to: to,
      scope: _shiftScope,
      today: _today,
    );
  }

  String? _shiftMessage(AppLocalizations l10n, String locale) {
    final edit = widget.editingScheduled;
    final to = _pendingShiftTo;
    if (edit == null || to == null) return null;
    final fmt = DateFormat.MMMd(locale);
    final oneOff = edit.recurrence.occurrence(1) == null;
    if (oneOff || _shiftScope == ShiftScope.series) {
      return l10n.shiftSavedSeries(fmt.format(to));
    }
    final from = edit.shift?.from ?? edit.originalNextDue;
    if (from == null || from == to) return null;
    return l10n.shiftSavedOne(fmt.format(from), fmt.format(to));
  }

  String? _shiftHint(AppLocalizations l10n, String locale) {
    final edit = widget.editingScheduled;
    if (edit == null || edit.recurrence.occurrence(1) == null) return null;
    final fmt = DateFormat.MMMd(locale);
    final to = _pendingShiftTo;
    if (to != null) {
      if (_shiftScope == ShiftScope.series) {
        return l10n.shiftHintSeries(fmt.format(to));
      }
      final from = edit.shift?.from ?? edit.originalNextDue;
      return from == null || from == to
          ? null
          : l10n.shiftHintOne(fmt.format(from));
    }
    final shift = edit.shift;
    return shift == null ? null : l10n.shiftHintOne(fmt.format(shift.from));
  }

  Future<void> _chooseRepeat() async {
    final date = _date;
    final chosen = await showRepeatSheet(
      context,
      today: date,
      initial: _repeat ?? RecurrencePreset.once.toRecurrence(start: date),
    );
    if (chosen != null && mounted) {
      setState(() {
        _repeat = chosen;
        _repeatEdited = true;
      });
    }
  }

  Future<void> _newCategory() async {
    final created = await showNewCategorySheet(
      context,
      initialType: _categoryType,
    );
    if (created == null || !mounted) return;
    setState(() {
      _type = created.type == CategoryType.income
          ? _EntryType.income
          : _EntryType.expense;
      _categoryId = created.id;
    });
  }

  Future<void> _save({
    required Account? account,
    required Account? toAccount,
    required String? categoryId,
    required String? categoryName,
  }) async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final cents = _cents;
    if (cents == null || cents <= 0) {
      showAppToast(context, l10n.amountRequired, kind: AppToastKind.warning);
      return;
    }
    if (account == null) return;
    if (_type == _EntryType.transfer && toAccount == null && !_lone) {
      showAppToast(
        context,
        l10n.transferNeedsTwoAccounts,
        kind: AppToastKind.warning,
      );
      return;
    }
    final future = _isFuture;
    final locale = Localizations.localeOf(context).languageCode;
    final shiftMessage = _shiftMessage(l10n, locale);
    setState(() => _saving = true);
    try {
      await _write(
        l10n: l10n,
        account: account,
        toAccount: toAccount,
        cents: cents,
        categoryId: categoryId,
        categoryName: categoryName,
      );
    } on BudgetError {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, l10n.transactionLocked, kind: AppToastKind.warning);
      return;
    }
    final message =
        shiftMessage ??
        (future
            ? l10n.scheduledSaved(DateFormat.MMMd(locale).format(_date))
            : l10n.transactionSaved);
    if (!mounted) return;
    showAppToast(context, message);
    navigator.pop();
  }

  Future<void> _write({
    required AppLocalizations l10n,
    required Account account,
    required Account? toAccount,
    required int cents,
    required String? categoryId,
    required String? categoryName,
  }) async {
    final isTransfer = _type == _EntryType.transfer;
    final personId = _person(_jointAccount(account, toAccount));
    final accounts = ref.read(accountRepositoryProvider);
    // The default label of a transfer received empty stays empty.
    final keepsEmpty =
        _lone &&
        _labelController.text.trim().isEmpty &&
        (widget.editing?.label ?? widget.editingScheduled?.label) == '';
    final label = keepsEmpty
        ? ''
        : resolveLabel(
            _labelController.text,
            fallback: isTransfer
                ? l10n.transferLabel
                : categoryName ?? l10n.segmentExpense,
          );
    final scheduledEdit = widget.editingScheduled;
    if (scheduledEdit != null) {
      await updateScheduledPayment(
        ref.read(useCaseRefProvider),
        _withShift(
          ScheduledPayment(
            id: scheduledEdit.id,
            accountId: scheduledEdit.accountId,
            // A lone transfer keeps its direction: its type does not say it.
            amount: Money(
              (_lone
                      ? scheduledEdit.amount.cents >= 0
                      : _type == _EntryType.income)
                  ? cents
                  : -cents,
            ),
            categoryId: isTransfer && !_lone ? null : categoryId,
            label: label,
            kind: scheduledEdit.kind,
            recurrence: _repeat ?? scheduledEdit.recurrence,
            toAccountId: scheduledEdit.toAccountId,
            materializedThrough: scheduledEdit.materializedThrough,
            active: scheduledEdit.active,
            shift: _repeatEdited ? null : scheduledEdit.shift,
            personId: personId,
          ),
        ),
        overrideShared: _lone && !_locked,
      );
      return;
    }
    final editing = widget.editing;
    if (editing != null) {
      final signed = editing.transferId != null
          ? editing.amount.cents < 0
                ? -cents
                : cents
          : _type == _EntryType.expense
          ? -cents
          : cents;
      await updateTransaction(
        repository: ref.read(transactionRepositoryProvider),
        transaction: Transaction(
          id: editing.id,
          accountId: editing.accountId,
          date: _date,
          amount: _fixedByBank ? editing.amount : Money(signed),
          categoryId: editing.transferId != null && !_lone ? null : categoryId,
          label: label,
          source: editing.source,
          transferId: editing.transferId,
          scheduledPaymentId: editing.scheduledPaymentId,
          bankReference: editing.bankReference,
          personId: personId,
        ),
        overrideBank: _unlocked,
        overrideShared: _lone && !_locked,
        accounts: accounts,
      );
      return;
    }
    final repository = ref.read(transactionRepositoryProvider);
    final clock = ref.read(clockProvider);
    final repeat = _repeat;
    final scheduled = ref.read(scheduledPaymentRepositoryProvider);
    if (_isFuture) {
      await scheduleEntry(
        repository: scheduled,
        date: _date,
        recurrence: repeat,
        accountId: account.id,
        toAccountId: isTransfer ? toAccount?.id : null,
        amount: Money(_type == _EntryType.income ? cents : -cents),
        label: label,
        categoryId: isTransfer ? null : categoryId,
        personId: personId,
        accounts: accounts,
      );
      return;
    }
    if (_type == _EntryType.transfer) {
      await addTransfer(
        repository: repository,
        clock: clock,
        fromAccountId: account.id,
        toAccountId: toAccount!.id,
        amount: Money(cents),
        label: label,
        date: _date,
        personId: personId,
        accounts: accounts,
      );
    } else {
      await addTransaction(
        repository: repository,
        clock: clock,
        accountId: account.id,
        amount: Money(_type == _EntryType.expense ? -cents : cents),
        label: label,
        categoryId: categoryId,
        date: _date,
        personId: personId,
        accounts: accounts,
      );
    }
    if (repeat != null) {
      await scheduleRepeat(
        repository: scheduled,
        recurrence: repeat,
        accountId: account.id,
        toAccountId: isTransfer ? toAccount?.id : null,
        amount: Money(_type == _EntryType.income ? cents : -cents),
        label: label,
        categoryId: isTransfer ? null : categoryId,
        personId: personId,
        accounts: accounts,
      );
    }
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final scheduledEdit = widget.editingScheduled;
    if (scheduledEdit != null) {
      final repository = ref.read(scheduledPaymentRepositoryProvider);
      if (!await confirmDeleteScheduled(context)) return;
      await repository.delete(scheduledEdit.id);
      navigator.pop();
      return;
    }
    final repository = ref.read(transactionRepositoryProvider);
    final confirmed = await confirmDeleteOperation(context, widget.editing!);
    if (!confirmed) return;
    await deleteTransaction(
      repository: repository,
      id: widget.editing!.id,
      overrideShared: _lone && !_locked,
    );
    navigator.pop();
  }

  Future<void> _unlock() async {
    if (await confirmEditAnyway(context) && mounted) {
      setState(() => _unlocked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories = _categories();
    // A lone transfer is not given a category it does not have.
    final category = _lone
        ? categories.where((c) => c.id == _categoryId).firstOrNull
        : categories.isEmpty
        ? null
        : categories.firstWhere(
            (c) => c.id == _categoryId,
            orElse: () => categories.first,
          );
    final account = _pick(
      accounts,
      _accountId ?? ref.watch(defaultAccountIdProvider),
    );
    final toAccount = _lone
        ? null
        : _pick(accounts, _toAccountId, excluding: account?.id);
    final joint = _jointAccount(account, toAccount);
    // Kept alive for the lock of a lone transfer.
    if (_lone) ref.watch(sharingStateProvider);
    final locked = _locked;

    final editing = widget.editing;
    final scheduledEdit = widget.editingScheduled;
    final top = _TopContent(
      editing: editing != null || scheduledEdit != null,
      showRepeat: editing == null,
      fixedByBank: _fixedByBank,
      lone: _lone,
      incoming: (_editedAmount?.cents ?? -1) >= 0,
      locked: locked,
      bankEntry: editing?.bankReference != null ? editing : null,
      unlocked: _unlocked,
      onUnlock: _unlock,
      onDelete: _delete,
      type: _type,
      amountController: _amountController,
      amountFocus: _amountFocus,
      labelController: _labelController,
      centsOf: () => _cents,
      editingId: editing?.id,
      categoryChosen: _categoryId != null,
      plainAmount: !_pristine,
      sign: _sign,
      categories: categories,
      selectedCategory: category,
      account: account,
      toAccount: toAccount,
      persons: joint == null ? null : jointPeopleOf(joint),
      personId: _person(joint),
      onPerson: (id) => setState(() => _personId = id),
      repeat: _repeat,
      today: _date,
      date: _pendingShiftTo ?? scheduledEdit?.nextDue ?? _date,
      todayDate: _today,
      onDate: locked
          ? null
          : scheduledEdit != null
          ? _chooseShift
          : _chooseDate,
      dateHint: scheduledEdit == null ? null : _shiftHint(l10n, locale),
      onRepeat: locked ? null : _chooseRepeat,
      onType: (t) => setState(() => _type = t),
      onCategory: (c) => setState(() => _categoryId = c.id),
      onNewCategory: _newCategory,
      onAccount: editing != null || scheduledEdit != null
          ? null
          : () => _chooseAccount(
              accounts: accounts,
              selectedId: account?.id,
              onChosen: (id) => setState(() => _accountId = id),
            ),
      onToAccount: editing != null || scheduledEdit != null
          ? null
          : () => _chooseAccount(
              accounts: accounts.where((a) => a.id != account?.id).toList(),
              selectedId: toAccount?.id,
              onChosen: (id) => setState(() => _toAccountId = id),
            ),
    );
    final bottom = Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: FilledButton(
          key: const Key('add.save'),
          onPressed: _saving
              ? null
              : () => _save(
                  account: account,
                  toAccount: toAccount,
                  categoryId: category?.id,
                  categoryName: category?.name,
                ),
          style: FilledButton.styleFrom(
            backgroundColor: p.ink,
            foregroundColor: p.card,
            shape: const StadiumBorder(),
          ),
          child: Text(
            _isFuture ? l10n.scheduleButton : l10n.saveButton,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: p.card,
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: scheduledEdit != null
                  ? l10n.editScheduledTitle
                  : editing != null
                  ? l10n.editTransactionTitle
                  : l10n.newTransactionTitle,
              closeTooltip: l10n.closeTooltip,
            ),
            Expanded(child: SingleChildScrollView(child: top)),
            bottom,
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.closeTooltip});

  final String title;
  final String closeTooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Tooltip(
            message: closeTooltip,
            child: Semantics(
              button: true,
              label: closeTooltip,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.bg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded, color: p.ink, size: 22),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _TopContent extends StatelessWidget {
  const _TopContent({
    required this.editing,
    required this.showRepeat,
    required this.fixedByBank,
    required this.lone,
    required this.incoming,
    required this.locked,
    required this.bankEntry,
    required this.unlocked,
    required this.onUnlock,
    required this.onDelete,
    required this.type,
    required this.amountController,
    required this.amountFocus,
    required this.labelController,
    required this.centsOf,
    required this.editingId,
    required this.categoryChosen,
    required this.plainAmount,
    required this.sign,
    required this.categories,
    required this.selectedCategory,
    required this.account,
    required this.toAccount,
    required this.persons,
    required this.personId,
    required this.onPerson,
    required this.repeat,
    required this.today,
    required this.date,
    required this.todayDate,
    required this.onDate,
    required this.dateHint,
    required this.onRepeat,
    required this.onType,
    required this.onCategory,
    required this.onNewCategory,
    required this.onAccount,
    required this.onToAccount,
  });

  final bool editing;

  /// Whether the Répétition row shows (new entry or scheduled payment edit).
  final bool showRepeat;
  final bool fixedByBank;

  /// A transfer with one account only, [incoming] or not.
  final bool lone;
  final bool incoming;

  /// Its amount, date and deletion are changed on the other phone.
  final bool locked;
  final Transaction? bankEntry;
  final bool unlocked;
  final VoidCallback onUnlock;
  final VoidCallback onDelete;
  final _EntryType type;
  final TextEditingController amountController;
  final FocusNode amountFocus;
  final TextEditingController labelController;
  final int? Function() centsOf;
  final String? editingId;

  /// The category was picked (or belongs to the edited entry); before that
  /// the first one is a mere default, not echoed as a placeholder.
  final bool categoryChosen;
  final bool plainAmount;
  final String sign;
  final List<Category> categories;
  final Category? selectedCategory;
  final Account? account;
  final Account? toAccount;

  /// The persons of the joint account; null hides « Fait par ».
  final JointPeople? persons;
  final String? personId;
  final ValueChanged<String> onPerson;
  final Recurrence? repeat;
  final DateTime today;
  final DateTime date;
  final DateTime todayDate;
  final VoidCallback? onDate;
  final String? dateHint;
  final VoidCallback? onRepeat;
  final ValueChanged<_EntryType> onType;
  final ValueChanged<Category> onCategory;
  final VoidCallback onNewCategory;
  final VoidCallback? onAccount;
  final VoidCallback? onToAccount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final repeating = repeat != null && repeat!.occurrence(1) != null;
    final locale = Localizations.localeOf(context).languageCode;
    final euroFirst = locale != 'fr';
    final amountStyle = TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w700,
      color: p.ink,
    );
    final labelSection = _LabelSection(
      controller: labelController,
      amountController: amountController,
      centsOf: centsOf,
      category: type == _EntryType.transfer ? null : selectedCategory,
      categoryChosen: categoryChosen,
      transfer: type == _EntryType.transfer,
      date: today,
      editingId: editingId,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bankEntry != null)
            BankCard(entry: bankEntry!, unlocked: unlocked, onUnlock: onUnlock),
          if (!editing)
            _Segment(
              labels: [
                l10n.segmentExpense,
                l10n.segmentIncome,
                l10n.segmentTransfer,
              ],
              selected: type.index,
              onSelect: (i) => onType(_EntryType.values[i]),
            ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('add.amount'),
            controller: amountController,
            focusNode: amountFocus,
            autofocus: !editing,
            readOnly: fixedByBank || locked,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: amountStyle,
            decoration: InputDecoration(
              border: InputBorder.none,
              prefixText: plainAmount ? (euroFirst ? '$sign€' : sign) : null,
              suffixText: plainAmount && !euroFirst ? '€' : null,
              prefixStyle: amountStyle,
              suffixStyle: amountStyle,
            ),
          ),
          Center(
            child: _DatePill(
              label: _dateLabel(l10n, locale, date, todayDate),
              onTap: onDate,
            ),
          ),
          if (dateHint != null)
            Center(
              child: Text(
                dateHint!,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ),
          if (fixedByBank)
            Center(
              child: Text(
                l10n.fixedByBankHint,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ),
          if (locked)
            Padding(
              key: const Key('add.sharedLock'),
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.sharedLockHint,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ),
          const SizedBox(height: 12),
          if (persons != null) ...[
            DoneByPicker(
              persons: persons!,
              selected: personId,
              onSelect: onPerson,
            ),
            const SizedBox(height: 12),
          ],
          if (type != _EntryType.transfer || lone) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    type == _EntryType.income || (lone && incoming)
                        ? l10n.categoryOfIncome
                        : l10n.categoryOfExpense,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onNewCategory,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.newCategoryButton,
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            CategoryGrid(
              categories: categories,
              selected: selectedCategory,
              onSelect: onCategory,
            ),
            const SizedBox(height: 12),
          ],
          labelSection,
          _OptionsBlock(
            children: [
              if (lone)
                _AccountRow(
                  label: incoming ? l10n.optionTo : l10n.optionFrom,
                  account: account,
                  onTap: null,
                )
              else if (type == _EntryType.transfer) ...[
                _AccountRow(
                  label: l10n.optionFrom,
                  account: account,
                  onTap: onAccount,
                ),
                _AccountRow(
                  label: l10n.optionTo,
                  account: toAccount,
                  onTap: onToAccount,
                ),
              ] else
                _AccountRow(
                  label: l10n.optionAccount,
                  account: account,
                  onTap: onAccount,
                ),
              if (showRepeat)
                _OptionRow(
                  leading: Icon(Icons.repeat_rounded, color: p.ink, size: 16),
                  leadingColor: repeating ? p.a2 : p.card,
                  label: l10n.optionRepeat,
                  value: repeat == null
                      ? l10n.repeatOnce
                      : repeatSummary(
                          repeat!,
                          today: today,
                          l10n: l10n,
                          locale: Localizations.localeOf(context).languageCode,
                        ),
                  onTap: onRepeat,
                ),
            ],
          ),
          if (editing && !locked)
            Center(
              child: TextButton(
                onPressed: onDelete,
                child: Text(
                  l10n.deleteButton,
                  style: TextStyle(color: p.negative),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _dateLabel(
  AppLocalizations l10n,
  String locale,
  DateTime date,
  DateTime today,
) {
  if (date == today) return l10n.dateToday;
  if (date == DateTime(today.year, today.month, today.day - 1)) {
    return l10n.dateYesterday;
  }
  if (date == DateTime(today.year, today.month, today.day + 1)) {
    return l10n.dateTomorrow;
  }
  return DateFormat.yMMMd(locale).format(date);
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      key: const Key('add.date'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: p.bg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The amount shaped for the language: `−4,20 €` / `−€4.20`.
String _displayAmount(String sign, int cents, String locale) {
  final money = Money(cents);
  return (sign == '−' ? -money : money).format(locale, signed: sign == '+');
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? p.ink : null,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: i == selected ? p.card : p.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionsBlock extends StatelessWidget {
  const _OptionsBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: children),
    );
  }
}

class _AccountRow extends ConsumerWidget {
  const _AccountRow({
    required this.label,
    required this.account,
    required this.onTap,
  });

  final String label;
  final Account? account;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final a = account;
    final balance = a == null
        ? null
        : ref.watch(accountBalanceProvider(a.id)).value;
    return _OptionRow(
      leading: const SizedBox.shrink(),
      leadingColor: a == null ? p.card : p.resolve(a.colorRef),
      label: label,
      value: a?.name ?? '',
      trailingText: balance?.format(locale),
      onTap: onTap,
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.leading,
    required this.leadingColor,
    required this.label,
    required this.value,
    this.trailingText,
    this.onTap,
  });

  final Widget leading;
  final Color leadingColor;
  final String label;
  final String value;
  final String? trailingText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: leadingColor,
                shape: BoxShape.circle,
              ),
              child: leading,
            ),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontSize: 13, color: p.textSecondary)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingText!,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ],
            Icon(Icons.chevron_right_rounded, color: p.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Title, free field and suggestion chips of the label.
class _LabelSection extends ConsumerWidget {
  const _LabelSection({
    required this.controller,
    required this.amountController,
    required this.centsOf,
    required this.category,
    required this.transfer,
    required this.date,
    required this.editingId,
    required this.categoryChosen,
  });

  final TextEditingController controller;
  final TextEditingController amountController;
  final int? Function() centsOf;
  final Category? category;
  final bool transfer;
  final DateTime date;
  final String? editingId;
  final bool categoryChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, amountController]),
      builder: (context, _) {
        final p = context.palette;
        final l10n = AppLocalizations.of(context);
        final text = controller.text;
        final cents = centsOf();
        final c = category;
        final suggestions = transfer || c == null
            ? const <String>[]
            : ref.watch(
                labelSuggestionsProvider((
                  categoryId: c.id,
                  categoryName: c.name,
                  cents: cents == null || cents <= 0 ? null : cents,
                  date: date,
                  text: text,
                  editingId: editingId,
                )),
              );
        final defaultName = transfer ? l10n.transferLabel : c?.name ?? '';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    l10n.labelTitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      suggestions.isNotEmpty
                          ? l10n.labelHintSuggestions
                          : l10n.labelHintEmpty(defaultName),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Semantics(
                label: l10n.labelFieldSemantics,
                child: TextField(
                  key: const Key('add.label'),
                  controller: controller,
                  maxLength: maxLabelLength,
                  maxLines: 1,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(fontSize: 14, color: p.ink),
                  decoration: InputDecoration(
                    hintText: transfer || categoryChosen ? defaultName : null,
                    counterText: '',
                    isDense: true,
                    constraints: const BoxConstraints(minHeight: 48),
                    filled: true,
                    fillColor: p.bg,
                    prefixIcon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: p.textSecondary,
                    ),
                    suffixIcon: text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.labelClearTooltip,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            onPressed: controller.clear,
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (suggestions.isNotEmpty)
                Semantics(
                  container: true,
                  label: l10n.labelSuggestionsSemantics,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final s in suggestions)
                          _LabelChip(
                            label: s,
                            selected:
                                s.toLowerCase() ==
                                text
                                    .trim()
                                    .replaceAll(RegExp(r'\s+'), ' ')
                                    .toLowerCase(),
                            onTap: () => controller.value = TextEditingValue(
                              text: s,
                              selection: TextSelection.collapsed(
                                offset: s.length,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      key: Key('add.labelSuggestion.$label'),
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: Container(
              height: 36,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? p.ink : p.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: selected ? p.ink : p.outline),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? p.card : p.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
