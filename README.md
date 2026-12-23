<p align="center">
  <img src="frontend/web/icons/Icon-192.png" width="88" alt="FlatLedger app icon">
</p>

<h1 align="center">FlatLedger</h1>

<p align="center">
  <b>Split household bills. See who owes whom. Keep a shared history.</b><br>
  A Flutter app for flatmates on Android, the web and the iPhone Home Screen.
</p>

<p align="center">
  <a href="https://flatledger-keshav.web.app/"><img alt="Open FlatLedger on the web" src="https://img.shields.io/badge/Open_Web_App-087870?style=for-the-badge&amp;logo=googlechrome&amp;logoColor=white"></a>
  <a href="https://github.com/KESHAV-26-2004/FlatLedger/releases"><img alt="Android APK releases" src="https://img.shields.io/badge/Android_APK-Releases-173A35?style=for-the-badge&amp;logo=android&amp;logoColor=71E5D4"></a>
  <a href="https://keshav-developer.vercel.app/"><img alt="Keshav Verma's portfolio" src="https://img.shields.io/badge/Developer_Portfolio-202B3B?style=for-the-badge&amp;logo=vercel&amp;logoColor=white"></a>
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&amp;logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-0175C2?logo=dart&amp;logoColor=white">
  <img alt="Riverpod" src="https://img.shields.io/badge/Riverpod-4254A6">
  <img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&amp;logoColor=white">
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&amp;logoColor=222222">
  <img alt="Cloud Run" src="https://img.shields.io/badge/Cloud_Run-1A73E8?logo=googlecloud&amp;logoColor=white">
</p>

<p align="center">
  <a href="#preview">Screenshots</a> ·
  <a href="#ledger">How it works</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#recovery">Request recovery</a> ·
  <a href="#local">Local setup</a>
</p>

---

## 🏠 One ledger per household

One flatmate buys groceries, another pays the electricity bill, and only two people share a cab. FlatLedger lets each payer choose who took part and how to divide the cost. Everyone can then see the remaining balances and the expenses behind them.

Each group is called a **villa**. The same people can share a flat and travel together without mixing household bills with trip expenses.

**Try it** · [Open the web app](https://flatledger-keshav.web.app/) or [get the Android APK](https://github.com/KESHAV-26-2004/FlatLedger/releases). On iPhone, open the web app in Safari and choose **Share → Add to Home Screen**.

<a id="preview"></a>
## 📱 App preview

<table align="center">
  <tr>
    <td align="center" width="33%"><img src="screenshots/dashboard_page.png" width="240" alt="Dashboard"><br><b>Dashboard</b></td>
    <td align="center" width="33%"><img src="screenshots/home_page_light_mode.png" width="240" alt="Villa home · Light"><br><b>Villa home · Light</b></td>
    <td align="center" width="33%"><img src="screenshots/home_page_dark_mode.png" width="240" alt="Villa home · Dark"><br><b>Villa home · Dark</b></td>
  </tr>
  <tr>
    <td align="center" width="33%"><img src="screenshots/login_page.png" width="240" alt="Sign in"><br><b>Sign in</b></td>
    <td align="center" width="33%"><img src="screenshots/signup_page.png" width="240" alt="Create account"><br><b>Create account</b></td>
    <td align="center" width="33%"><img src="screenshots/create_villa_page.png" width="240" alt="Create a villa"><br><b>Create a villa</b></td>
  </tr>
  <tr>
    <td width="33%"></td>
    <td align="center" width="33%"><img src="screenshots/profile_avatar_page.png" width="240" alt="Profile and avatars"><br><b>Profile and avatars</b></td>
    <td width="33%"></td>
  </tr>
</table>

<a id="ledger"></a>
## 🧾 From a grocery bill to a balance

Riya pays **₹900** for groceries shared equally with Aarav and Keshav. Her own ₹300 share is already covered. Each flatmate owes her ₹300. When Aarav pays her ₹200 and records it, his balance drops to ₹100.

![The ₹900 grocery bill split three ways leaves Riya ₹400 to collect after Aarav’s partial payment.](diagrams/split-example.svg)

**FlatLedger records payments made outside the app.** It does not transfer money or hold funds.

| When you need to… | What you can do |
| --- | --- |
| Split rent, groceries or a ride | Pick the payer and participants. Split equally, enter exact amounts or assign weighted shares. |
| Settle part of a balance | Record a partial payment and see how much remains. |
| Correct an expense | Revoke it to reverse its effect on balances while keeping the original split in history. |
| Manage a household | Invite flatmates, review join requests and assign owner, admin, member or viewer access. |
| Trace a change | Review the villa’s activity and open the expense details to see each person’s share. |

<a id="architecture"></a>
## 🏗️ Production architecture

![Flutter sends authenticated requests to a Cloud Run API that checks villa permissions and commits ledger changes in Firestore.](diagrams/architecture.svg)

| Layer | Technology | Responsibility |
| --- | --- | --- |
| Client | Flutter, Dart, Riverpod | Shared Android and web UI, form state and balance views |
| Web delivery | Firebase Hosting | Serves the web app and its installable PWA assets |
| Identity | Firebase Authentication | Signs users in and supplies ID tokens for API requests |
| API | Node.js, Express, TypeScript on Cloud Run | Checks membership and permissions, validates splits and applies ledger rules |
| Storage | Cloud Firestore | Commits related expense, split, balance and activity changes together |

### Three decisions behind the ledger

- **Keep balances separate by villa.** If Aarav owes Riya ₹300 at home and Riya owes him ₹100 on a trip, the two ledgers keep those balances separate. Within one villa, opposite debts between the same two people offset each other.
- **Apply payments to the oldest debt first.** A ₹150 payment against an older ₹100 bill and a newer ₹200 bill clears the first and leaves ₹150 on the second.
- **Reuse unchanged data.** For supported reads, the client sends the cached response’s ETag. The API can reply with HTTP 304 when the data is unchanged, saving a repeat download.

<a id="recovery"></a>
## 📡 What if the connection drops after saving?

The server can save an expense just before the phone loses its connection. If the app sent a fresh expense on every retry, the same bill could appear twice.

![The app looks up the original request key after a lost response. A confirmed save ends the flow, while an unresolved request is checked before retry.](diagrams/expense-recovery.svg)

The client saves a unique **idempotency key** for the submission. The production API stores the result under that key in the same transaction as the expense.

| What the app finds | What happens next |
| --- | --- |
| The server already saved the expense | Show success and refresh the ledger. |
| No result, and the request is under 24 hours old | **Try again** checks once more before resending the same details with the original key. |
| No result after 24 hours | Direct the user to expense history for review. |
| The status check cannot reach the server | Keep the request pending without submitting another expense. |

This protects retries of the original submission. A separately entered expense is a new request, even if the title and amount match.

## 📂 Inside this repository

This public repository includes the Flutter client, a sample API and the project visuals. The production API and Firestore security rules are private.

```text
FlatLedger/
├── frontend/
│   ├── lib/
│   │   ├── features/     Screens and user flows
│   │   ├── providers/    Riverpod state and refresh logic
│   │   └── services/     API calls, local cache and calculations
│   ├── test/             Widget and service tests
│   └── web/              Web app shell and icons
├── demo-server/          Express API with in-memory sample data
├── diagrams/             Editable SVG diagrams
└── screenshots/          App preview images
```

<a id="local"></a>
## 🛠️ Run locally

### 1. Explore the sample API

You only need Node.js, npm and Git for this step.

```bash
git clone https://github.com/KESHAV-26-2004/FlatLedger.git
cd FlatLedger/demo-server
npm install
npm start
```

Open [the health check](http://localhost:8080/health) or [the sample villa](http://localhost:8080/api/villas). The [demo server](demo-server/server.js) returns fixed examples for selected read endpoints. It does not persist expenses, process payments or enforce production permissions.

### 2. Launch the Flutter web client

Use Flutter with Dart 3.7.2 or a compatible newer 3.x release, Chrome, the Firebase CLI and the FlutterFire CLI. The public client ships with [placeholder Firebase settings](frontend/lib/firebase_options.dart). Choose your own Firebase project, configure the web platform and enable Email/Password sign-in.

In a second terminal, start from the repository root.

```bash
cd frontend
flutter pub get
flutterfire configure --platforms=web
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080/api
```

The client still uses Firebase Authentication. Screens that require endpoints missing from the sample API can’t complete their full workflow locally.

### 3. Check the client

From the `frontend` directory, run the analyzer and test suite.

```bash
flutter analyze
flutter test
```

| Test suite | What it checks |
| --- | --- |
| [Split calculations](frontend/test/services/split_calculator_service_test.dart) | How the bill is divided among participants |
| [Villa isolation](frontend/test/services/accounting_isolation_test.dart) | Whether a payment in one villa can change another villa’s balances |
| [Expense confirmation](frontend/test/expense_motion_test.dart) | Lost responses, retries, expired requests and revocation feedback |
| [Cache and recovery](frontend/test/services/recovery_and_cache_test.dart) | How pending operations and cached data are handled |

---

## 👨‍💻 Author

**Keshav Verma**<br>
B.Tech Computer Science & Engineering · Bennett University

[Portfolio](https://keshav-developer.vercel.app/) · [LinkedIn](https://www.linkedin.com/in/keshav262004) · [GitHub](https://github.com/KESHAV-26-2004)

## 💬 Support

For app support, [email Keshav](mailto:keshukumar49@gmail.com). Include your device, the screen you were using and what happened. Please leave out private financial details.

If FlatLedger helped your household or you found the implementation useful, consider giving the repository a ⭐.
