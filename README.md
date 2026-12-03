# MU Food Delivery

Personal sales, expense, debt, and food-business tracking app for Tanzania, built with Flutter and Firebase.

- Firebase project: `estroshopstz`
- Android/iOS bundle: `com.mufood.mzumbefood`
- Auth: Firebase Email/Password only
- Data: Cloud Firestore, scoped to `users/{uid}/...`
- Logo/brand: `assets/logow.png`

## Requirements

- Flutter `3.47.0`
- Dart `3.13.0`
- Firebase CLI `15.22.4` or newer
- Android SDK and device/emulator for Android testing
- Access to Firebase project `estroshopstz`

## Setup

1. Install dependencies:

   ```bash
   flutter pub get
   ```

2. Firebase options are already generated in `lib/firebase_options.dart`. To regenerate them:

   ```bash
   flutterfire configure \
     --project=estroshopstz \
     --platforms=android,ios \
     --android-package-name=com.mufood.mzumbefood \
     --ios-bundle-id=com.mufood.mzumbefood \
     --display-name="MU Food Delivery" \
     -y
   ```

3. In Firebase Console, enable **Authentication → Sign-in Method → Email/Password**.

4. Create Cloud Firestore in `estroshopstz` if it has not been created.

5. Deploy security rules and indexes:

   ```bash
   firebase deploy --only firestore:rules,firestore:indexes --project estroshopstz
   ```

6. Run on a connected Android device:

   ```bash
   flutter devices
   flutter run -d <device-id>
   ```

## Verification

Run static analysis and the automated suite:

```bash
flutter analyze
flutter test
```

Manual Firebase verification still required:

1. Create a new account with Email/Password.
2. Add a sale, expense, debt, debt payment, menu item, ingredient, mishkaki record, sack, personal expense, and personal income.
3. Confirm documents appear under `users/{uid}/...` in Firestore.
4. Sign out and sign back in; confirm the same records reappear.
5. Confirm the app can read and write documents after signup.

## Where things live

| Area | Location |
| --- | --- |
| App entry and Firebase initialization | `lib/main.dart` |
| Routes | `lib/core/router.dart` |
| Theme | `lib/core/theme.dart` |
| Strings | `lib/core/strings.dart` |
| Money/date/aggregation logic | `lib/core/format.dart`, `lib/core/logic.dart` |
| Models | `lib/models/models.dart` |
| Firestore repository and in-memory test repository | `lib/data/repository.dart` |
| Firebase auth and fake auth | `lib/data/auth.dart` |
| Typed Firestore API | `lib/data/store.dart` |
| Auth/data providers | `lib/providers.dart` |
| Shared widgets | `lib/widgets/common.dart` |
| Screens | `lib/screens/` |
| Firestore rules | `firestore.rules` |
| Firestore indexes | `firestore.indexes.json` |
| Firebase CLI config | `firebase.json` |
| Tests | `test/` |
| Logo | `assets/logow.png` |

## Firestore layout

All business and personal data is stored under the signed-in user's document:

```text
users/{uid}/profile/profile
users/{uid}/settings/business
users/{uid}/menuItems/{itemId}
users/{uid}/ingredients/{ingredientId}
users/{uid}/sales/{saleId}
users/{uid}/expenses/{expenseId}
users/{uid}/expenseNames/{nameId}
users/{uid}/customers/{customerId}
users/{uid}/orders/{orderId}
users/{uid}/employees/{employeeId}
users/{uid}/attendance/{attendanceId}
users/{uid}/eggLedger/{entryId}
users/{uid}/stockMovements/{movementId}
users/{uid}/cashTransactions/{transactionId}
users/{uid}/mishkaki/{saleId}
users/{uid}/mishkakiStock/{stockId}
users/{uid}/sacks/{sackId}
users/{uid}/debts/{debtId}
users/{uid}/debtPayments/{paymentId}
users/{uid}/personalExpenses/{expenseId}
users/{uid}/personalIncome/{incomeId}
```

Security rules allow only the authenticated owner to read or write `users/{uid}/...`. Nothing else in the Firebase project is exposed by the app.

## Sack cycle rules

- The new accounting cycle starts when the owner activates **sack 8** from Business settings.
- Existing sacks, sales and expenses stay untouched; no historical revenue or cost is imported into the new cycle.
- Every new sale and expense is stamped with the active sack id.
- The active sack starts with the owner-entered opening potato stock (`110000` default).
- Estimated profit uses the active sack's sales, ingredient cost, sack cost, expenses and worked-day wages.
- Closing a sack requires a confirmed profit and immediately opens the next sack number.
- Online orders are delivery/app orders for this app; orders are not tagged to a different business.

## Business rules

- Sales, expenses, mishkaki, sacks, and debts affect business totals.
- Debt payments count as revenue on the date received.
- Personal income and personal expenses never affect business totals.
- Ingredient costs and `otherCost` are captured on each sale line for historical profit accuracy.
- Money is stored with full precision and displayed as whole Tanzanian shillings.
- Batch entry saves every food item as its own order with its own date, note, sack link and debt.
- Run the business with `6` buckets per sack and `25–30` plates per bucket.
- A tray of `30` eggs costs `9500`; chips mayai reserves 2 eggs per order and the app keeps the reserved amount visible.
- Egg purchase is recorded once as stock and once as an expense; ingredient costing must not add it a second time.
- Marking an order **delivered** creates the matching sale once and links it back to the order.
- Customers are deduplicated by normalized phone/name, whether they walk in or order online.
- Employee wages count only on days marked as worked.
- Cash in/out and cash reconciliation are tracked separately from sales and expenses.
- Every screen has a back action; subpages use push navigation so back returns instead of exiting the app.
- The floating bottom bar keeps Home centered and follows the active route.

## Test coverage

- Unit tests: formatting, day keys, revenue/profit totals, debt direction, sack day grouping.
- Widget tests: shared widgets, back-enabled headers, batch order controls and every screen.
- Flow tests: debt payment flow, sample menu seeding, personal/business separation, expense-name usage.
- New coverage targets: sack activation/close, active-sack sale tagging, customer dedupe, order delivery, egg reserve, payroll, cash and stock summaries.

## Completion checklist

| Item | Status |
| --- | --- |
| Flutter project scaffold | Done |
| Dependencies and assets | Done |
| Firebase registration and options | Done |
| Launcher icon and native splash | Done |
| Theme, routing, shared widgets | Done |
| All models and typed Firestore API | Done |
| Email/password auth screens | Done |
| Sales, expenses, menu, ingredients, mishkaki, sacks, debts | Done |
| Customers, orders, employees, inventory, cash | Done |
| Sack 8 activation, auto-tagging and close workflow | Done |
| Analytics charts and reports | Done |
| Profile, personal budget, personal income, expense names | Done |
| Firestore rules and indexes written | Done |
| Static analysis | Run `flutter analyze` before release |
| Automated tests | Run `flutter test` before release |
| Firestore owner-only rules deployment | Pending deploy |
| Live Firebase signup/write/signout/signin verification | Pending |
| iOS simulator verification | Not available on Windows |
