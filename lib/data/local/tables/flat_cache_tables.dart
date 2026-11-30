import 'package:drift/drift.dart';

/// Offline read cache for flats (non-authoritative; PostgreSQL RLS is authoritative).
class CachedFlats extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get flatDescription => text().nullable()();
  TextColumn get createdBy => text()();
  TextColumn get status => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for flat members and restricted co-member profiles.
class CachedFlatMembers extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get userId => text()();
  TextColumn get role => text()();
  TextColumn get status => text()();
  TextColumn get fullName => text()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get upiId => text().nullable()();
  DateTimeColumn get joinedAt => dateTime()();
  DateTimeColumn get leftAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for recurring bill configurations (non-authoritative).
class CachedRecurringBills extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  IntColumn get expectedAmountPaise => integer()();
  TextColumn get frequency => text()();
  IntColumn get dueDay => integer()();
  BoolColumn get active => boolean()();
  TextColumn get createdBy => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for monthly bill instances (non-authoritative).
class CachedBillInstances extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get recurringBillId => text()();
  DateTimeColumn get billingMonth => dateTime()();
  IntColumn get expectedAmountPaise => integer()();
  IntColumn get actualAmountPaise => integer().nullable()();
  DateTimeColumn get dueDate => dateTime()();
  TextColumn get status => text()();
  DateTimeColumn get paidAt => dateTime().nullable()();
  TextColumn get createdBy => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for normalized payment events (non-authoritative; never stores raw SMS/notification text).
class CachedPaymentEvents extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get billInstanceId => text().nullable()();
  IntColumn get amountPaise => integer()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get detectedAt => dateTime()();
  TextColumn get paymentMethod => text()();
  TextColumn get source => text()();
  TextColumn get reference => text().nullable()();
  TextColumn get referenceHash => text().nullable()();
  TextColumn get status => text()();
  TextColumn get createdBy => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for expense drafts (non-authoritative; NOT official expenses).
class CachedExpenseDrafts extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get paymentEventId => text().nullable()();
  TextColumn get billInstanceId => text().nullable()();
  TextColumn get createdBy => text()();
  TextColumn get payerMemberId => text().nullable()();
  IntColumn get amountPaise => integer()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  TextColumn get draftSource => text()();
  TextColumn get status => text()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for authoritative official expenses (non-authoritative cache).
class CachedExpenses extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get expenseDraftId => text().nullable()();
  TextColumn get paymentEventId => text().nullable()();
  TextColumn get billInstanceId => text().nullable()();
  TextColumn get createdBy => text()();
  TextColumn get payerMemberId => text().nullable()();
  IntColumn get amountPaise => integer()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for authoritative expense splits (non-authoritative cache).
class CachedExpenseSplits extends Table {
  TextColumn get id => text()();
  TextColumn get expenseId => text()();
  TextColumn get flatId => text()();
  TextColumn get memberId => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get createdBy => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for immutable ledger entries (non-authoritative cache).
class CachedLedgerEntries extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get expenseId => text()();
  TextColumn get memberId => text()();
  TextColumn get entryType => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get sourceSplitId => text().nullable()();
  TextColumn get createdBy => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for derived member balances (non-authoritative cache).
class CachedMemberBalances extends Table {
  TextColumn get flatId => text()();
  TextColumn get memberId => text()();
  IntColumn get creditPaise => integer()();
  IntColumn get debitPaise => integer()();
  IntColumn get balancePaise => integer()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {flatId, memberId};
}

/// Offline read cache for settlements (non-authoritative cache).
class CachedSettlements extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get fromMemberId => text()();
  TextColumn get toMemberId => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get status => text()();
  TextColumn get paymentMethod => text()();
  TextColumn get reference => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get initiatedAt => dateTime()();
  DateTimeColumn get confirmedAt => dateTime().nullable()();
  TextColumn get createdBy => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for reconciled outstanding member balances (non-authoritative cache).
class CachedMemberOutstandingBalances extends Table {
  TextColumn get flatId => text()();
  TextColumn get memberId => text()();
  IntColumn get ledgerCreditPaise => integer()();
  IntColumn get ledgerDebitPaise => integer()();
  IntColumn get ledgerBalancePaise => integer()();
  IntColumn get settlementPaidPaise => integer()();
  IntColumn get settlementReceivedPaise => integer()();
  IntColumn get outstandingBalancePaise => integer()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {flatId, memberId};
}

/// Offline read cache for authoritative monthly statements (non-authoritative cache).
class CachedMonthlyStatements extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get billingMonth => text()();
  DateTimeColumn get periodStartAt => dateTime()();
  DateTimeColumn get periodEndAt => dateTime()();
  TextColumn get status => text()();
  DateTimeColumn get generatedAt => dateTime()();
  TextColumn get generatedBy => text()();
  DateTimeColumn get finalizedAt => dateTime().nullable()();
  TextColumn get finalizedBy => text().nullable()();
  IntColumn get totalExpensePaise => integer()();
  IntColumn get totalCreditsPaise => integer()();
  IntColumn get totalDebitsPaise => integer()();
  IntColumn get totalCompletedSettlementPaise => integer()();
  IntColumn get totalPendingSettlementPaise => integer()();
  IntColumn get totalCancelledSettlementPaise => integer()();
  IntColumn get closingNetBalancePaise => integer()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for statement delivery history (non-authoritative cache).
class CachedStatementDeliveries extends Table {
  TextColumn get id => text()();
  TextColumn get statementId => text()();
  TextColumn get flatId => text()();
  TextColumn get memberId => text()();
  TextColumn get channel => text()();
  TextColumn get status => text()();
  TextColumn get recipient => text().nullable()();
  TextColumn get subject => text().nullable()();
  TextColumn get externalReference => text().nullable()();
  TextColumn get failureCode => text().nullable()();
  TextColumn get failureMessage => text().nullable()();
  DateTimeColumn get attemptedAt => dateTime()();
  DateTimeColumn get deliveredAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for personal transactions (non-authoritative cache).
class CachedPersonalTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get fromMemberId => text()();
  TextColumn get toMemberId => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get description => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get createdBy => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for personal balances (non-authoritative cache).
class CachedPersonalBalances extends Table {
  TextColumn get flatId => text()();
  TextColumn get memberId => text()();
  IntColumn get moneyGivenPaise => integer()();
  IntColumn get moneyReceivedPaise => integer()();
  IntColumn get balancePaise => integer()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {flatId, memberId};
}

/// Offline read cache for personal repayments (non-authoritative cache).
class CachedPersonalRepayments extends Table {
  TextColumn get id => text()();
  TextColumn get flatId => text()();
  TextColumn get fromMemberId => text()();
  TextColumn get toMemberId => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get description => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get createdBy => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Offline read cache for repayment-adjusted personal outstanding balances.
class CachedPersonalOutstandingBalances extends Table {
  TextColumn get flatId => text()();
  TextColumn get debtorMemberId => text()();
  TextColumn get creditorMemberId => text()();
  IntColumn get outstandingPaise => integer()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey =>
      {flatId, debtorMemberId, creditorMemberId};
}

/// Offline read cache for user-scoped informational notifications.
class CachedNotifications extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get flatId => text().nullable()();
  TextColumn get eventType => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get status => text()();
  DateTimeColumn get readAt => dateTime().nullable()();
  TextColumn get dedupKey => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Local-only detected Android notification candidates (Phase 9.1).
/// Never synchronized to Supabase.
class DetectedNotificationCandidates extends Table {
  TextColumn get id => text()();
  TextColumn get packageName => text()();
  TextColumn get notificationKey => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get dedupHash => text()();
  DateTimeColumn get postedAt => dateTime()();
  DateTimeColumn get receivedAt => dateTime()();
  TextColumn get status => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {dedupHash},
      ];
}
