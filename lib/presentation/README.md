# Presentation Layer - Phase 7 Implementation

This directory contains the presentation layer of the County Revenue Collection System, implementing the BLoC pattern for state management and providing a comprehensive UI for all user roles.

## 📁 Directory Structure

```
lib/presentation/
├── blocs/              # State management (BLoC/Cubit)
│   ├── auth/          # Authentication state management
│   ├── transaction/   # Transaction state management
│   ├── dashboard/     # Dashboard state management
│   ├── sync/          # Offline sync state management
│   ├── mpesa/         # M-Pesa payment state management
│   └── service/       # Services & wards state management
├── screens/           # UI screens
│   ├── auth/         # Authentication screens
│   ├── officer/      # Revenue officer screens
│   ├── supervisor/   # Supervisor screens
│   ├── cfo/          # CFO screens
│   └── shared/       # Shared screens
└── widgets/          # Reusable widgets
```

## ✅ Completed Components

### State Management (BLoCs)

#### 1. **Auth BLoC** (`blocs/auth/`)
- **Files**: `auth_state.dart`, `auth_cubit.dart`
- **Responsibilities**:
  - User authentication (login/logout)
  - User registration
  - Token management (access & refresh)
  - Password reset/change
  - Profile updates
  - Auto-authentication on app start
- **States**: Initial, Loading, Authenticated, Unauthenticated, Error, TokenRefreshing

#### 2. **Transaction BLoC** (`blocs/transaction/`)
- **Files**: `transaction_state.dart`, `transaction_cubit.dart`
- **Responsibilities**:
  - Create transactions (offline-first)
  - List/filter transactions with pagination
  - Search transactions
  - Update transaction status
  - Real-time transaction updates
  - Transaction statistics
- **States**: Initial, Loading, Loaded, Created, Updated, Deleted, Error, SearchResults, Stats

#### 3. **Dashboard BLoC** (`blocs/dashboard/`)
- **Files**: `dashboard_state.dart`, `dashboard_cubit.dart`
- **Responsibilities**:
  - Load dashboard summaries (today/week/month)
  - Revenue charts and analytics
  - Revenue breakdown by service/ward
  - Real-time dashboard updates
  - Role-based data filtering
- **States**: Initial, Loading, Loaded, Error, Refreshing

#### 4. **Sync BLoC** (`blocs/sync/`)
- **Files**: `sync_state.dart`, `sync_cubit.dart`
- **Responsibilities**:
  - Batch sync pending transactions
  - Retry failed syncs
  - Sync queue management
  - Progress tracking
  - Auto-sync when online
- **States**: Initial, Idle, InProgress, Success, PartialSuccess, Error, Cancelled, QueueLoaded

#### 5. **M-Pesa BLoC** (`blocs/mpesa/`)
- **Files**: `mpesa_state.dart`, `mpesa_cubit.dart`
- **Responsibilities**:
  - Initiate STK push payments
  - Phone number validation
  - Payment status polling (30 attempts, 2s interval)
  - Timeout handling
  - Payment cancellation
- **States**: Initial, Validating, Processing, PromptSent, CheckingStatus, Success, Pending, Cancelled, Failed, Error

#### 6. **Service BLoC** (`blocs/service/`)
- **Files**: `service_state.dart`, `service_cubit.dart`
- **Responsibilities**:
  - Service CRUD operations (CFO only)
  - Service search and filtering
  - Ward management
  - Real-time updates
  - Sync from server
- **States**: Initial, Loading, Loaded, DetailLoaded, Created, Updated, Deleted, SearchResults, Syncing, Synced, Error

### UI Screens

#### Authentication Screens (`screens/auth/`)

##### 1. **Login Screen** (`login_screen.dart`)
- Email/password authentication
- Remember me functionality
- Form validation
- Loading states
- Error handling
- Forgot password link

##### 2. **Forgot Password Screen** (`forgot_password_screen.dart`)
- Email input for password reset
- Form validation
- Success/error feedback
- Back to login navigation

## 🎯 Key Features

### State Management
- ✅ Clean architecture with proper separation of concerns
- ✅ Cubit pattern for predictable state management
- ✅ Comprehensive error handling
- ✅ Loading states for all async operations
- ✅ Real-time updates via stream subscriptions
- ✅ Proper resource cleanup (dispose methods)

### Offline-First Architecture
- ✅ Local-first transaction creation
- ✅ Sync queue management
- ✅ Conflict resolution
- ✅ Retry logic with exponential backoff
- ✅ Progress tracking

### Security
- ✅ JWT token management
- ✅ Secure token storage
- ✅ Auto token refresh
- ✅ Role-based access control
- ✅ County isolation at state level

### User Experience
- ✅ Responsive UI design
- ✅ Form validation
- ✅ Loading indicators
- ✅ Error messages
- ✅ Success feedback
- ✅ Smooth navigation

## 📋 Remaining Tasks

### Screens to Implement

#### Officer Screens (`screens/officer/`)
- [ ] Officer Dashboard - Today's collections, quick actions
- [ ] New Payment Screen - Service selection, amount entry
- [ ] Payment Method Screen - M-Pesa/Cash/Card selection
- [ ] Transaction History - List with filters
- [ ] Receipt Preview - Print/share receipt
- [ ] QR Scanner - Scan QR codes for payments

#### Supervisor Screens (`screens/supervisor/`)
- [ ] Supervisor Dashboard - Ward performance overview
- [ ] Ward Performance - Detailed ward analytics
- [ ] Disputes List - Handle disputed transactions

#### CFO Screens (`screens/cfo/`)
- [ ] CFO Dashboard - County-wide revenue overview
- [ ] Reports Screen - Generate and export reports
- [ ] Analytics Screen - Charts and trends
- [ ] Manage Services - CRUD for revenue services
- [ ] Manage Officers - CRUD for users

#### Shared Screens (`screens/shared/`)
- [ ] Profile Screen - User profile and settings

### Widgets to Implement (`widgets/`)
- [ ] Offline Banner - Show when offline
- [ ] Custom App Bar - Reusable app bar
- [ ] Bottom Nav Bar - Role-based navigation
- [ ] Revenue Chart - Bar/line charts
- [ ] Transaction List Tile - Transaction item widget
- [ ] Role Guard - Show/hide based on role
- [ ] Loading Overlay - Full-screen loading
- [ ] Service Dropdown - Service selection
- [ ] M-Pesa PIN Dialog - PIN input
- [ ] Empty State - Empty list placeholder

### Assets
- [ ] App logo and splash images
- [ ] Translation files (i18n)

## 🔧 Usage Examples

### Using Auth BLoC
```dart
// Login
context.read<AuthCubit>().login(
  email: 'user@example.com',
  password: 'password123',
);

// Check auth status
context.read<AuthCubit>().checkAuthStatus();

// Logout
context.read<AuthCubit>().logout();
```

### Using Transaction BLoC
```dart
// Create transaction
context.read<TransactionCubit>().createTransaction(
  serviceId: 'service-id',
  serviceName: 'Parking Fee',
  amount: 200.0,
  paymentMethod: 'mpesa',
);

// Load transactions
context.read<TransactionCubit>().getTransactions(
  startDate: DateTime.now().subtract(Duration(days: 7)),
  endDate: DateTime.now(),
);
```

### Using M-Pesa BLoC
```dart
// Initiate payment
context.read<MpesaCubit>().initiatePayment(
  phoneNumber: '0712345678',
  amount: 200.0,
  accountReference: 'TXN-001',
  transactionDesc: 'Parking Fee',
);

// Check payment status
context.read<MpesaCubit>().checkPaymentStatus(checkoutRequestId);
```

### Using Sync BLoC
```dart
// Sync pending transactions
context.read<SyncCubit>().syncPendingTransactions();

// Load sync queue status
context.read<SyncCubit>().loadSyncQueueStatus();

// Auto-sync
context.read<SyncCubit>().autoSync();
```

## 🏗️ Architecture Principles

1. **Separation of Concerns**: Each BLoC handles a specific domain
2. **Single Responsibility**: Each state represents a single UI state
3. **Immutability**: All states are immutable
4. **Testability**: BLoCs are easily testable
5. **Scalability**: Easy to add new features
6. **Maintainability**: Clear structure and naming

## 📝 Notes

- All BLoCs implement proper cleanup in `close()` method
- Stream subscriptions are cancelled to prevent memory leaks
- Error handling is comprehensive across all BLoCs
- Loading states are provided for all async operations
- Real-time updates use stream subscriptions
- Offline-first approach for critical operations

## 🚀 Next Steps

1. Implement remaining screens (Officer, Supervisor, CFO)
2. Create reusable widgets
3. Add assets (logos, translations)
4. Implement navigation/routing
5. Add integration tests
6. Performance optimization
7. Accessibility improvements

---

**Status**: Phase 7 - State Management Complete ✅ | UI Screens In Progress 🚧

**Last Updated**: 2026-06-10