import 'package:drift/drift.dart';

/// Transactions table definition
@DataClassName('TransactionData')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get transactionRef => text().named('transaction_ref')();
  TextColumn get countyId => text().named('county_id')();
  TextColumn get officerId => text().named('officer_id')();
  TextColumn get wardId => text().named('ward_id')();
  TextColumn get serviceId => text().named('service_id')();
  TextColumn get serviceName => text().named('service_name')();
  RealColumn get amount => real()();
  TextColumn get paymentMethod => text().named('payment_method')();
  TextColumn get status => text()();
  TextColumn get payerName => text().named('payer_name').nullable()();
  TextColumn get payerPhone => text().named('payer_phone').nullable()();
  TextColumn get mpesaReceiptNumber =>
      text().named('mpesa_receipt_number').nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isSynced =>
      boolean().named('is_synced').withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at').nullable()();
  DateTimeColumn get syncedAt => dateTime().named('synced_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Sync queue table definition
@DataClassName('SyncQueueData')
class SyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId => text().named('transaction_id')();
  TextColumn get payload => text()(); // JSON string
  IntColumn get retryCount =>
      integer().named('retry_count').withDefault(const Constant(0))();
  TextColumn get status => text()(); // pending, syncing, failed, synced
  TextColumn get errorMessage => text().named('error_message').nullable()();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get lastAttemptAt =>
      dateTime().named('last_attempt_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Revenue services table definition
@DataClassName('RevenueServiceData')
class RevenueServices extends Table {
  TextColumn get id => text()();
  TextColumn get countyId => text().named('county_id')();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  RealColumn get amount => real()();
  TextColumn get serviceType => text().named('service_type')();
  BoolColumn get isActive =>
      boolean().named('is_active').withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Wards table definition
@DataClassName('WardData')
class Wards extends Table {
  TextColumn get id => text()();
  TextColumn get countyId => text().named('county_id')();
  TextColumn get name => text()();
  TextColumn get code => text()();
  BoolColumn get isActive =>
      boolean().named('is_active').withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// User cache table definition (for offline access)
@DataClassName('UserData')
class Users extends Table {
  TextColumn get id => text()();
  TextColumn get email => text()();
  TextColumn get name => text()();
  TextColumn get role => text()();
  TextColumn get countyId => text().named('county_id')();
  TextColumn get wardId => text().named('ward_id').nullable()();
  TextColumn get phoneNumber => text().named('phone_number').nullable()();
  BoolColumn get isActive =>
      boolean().named('is_active').withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// Made with Bob
