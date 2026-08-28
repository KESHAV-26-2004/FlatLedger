# FlatLedger Architecture

## Project

FlatLedger is a Flutter mobile application for managing shared expenses inside flats/villas.

The application is designed around a person-first model where a user can belong to multiple villas with different roles.

Target platforms:
- Android
- iOS


Backend:
- Firebase Authentication
- Cloud Firestore


State Management:
- Riverpod


Navigation:
- GoRouter


Theme:
- Dark mode first
- Light mode support later


---

# Core Product Concept

FlatLedger has two levels:

## 1. Person Level (Global)

A user can belong to multiple villas.

Example:

Keshav

- Paramount Villa
  Role: Admin

- Green Villa
  Role: Member


The personal dashboard shows:

- All joined villas
- Overall pending balance
- Villa-wise balance summary


Important:

Balances from different villas are NEVER mixed.

---

## 2. Villa Level (Context)

When a user opens a villa, the application enters that villa context.

Everything shown after this belongs only to that villa:

- Members
- Expenses
- Payments
- History
- Balances


Example:

Opening:

Paramount Villa

shows only:

Paramount Villa expenses
Paramount Villa members
Paramount Villa payments


---

# Architecture Pattern

Feature-based architecture with layered data flow.


Flow:

UI

↓

Providers

↓

Repositories

↓

Services

↓

Firebase


Rules:

- UI never directly accesses Firebase.
- Business logic stays outside widgets.
- Providers manage application state.
- Repositories coordinate data.
- Services communicate with Firebase.


---

# Folder Structure

Keep structure simple and understandable.

Avoid excessive splitting.

A file should be separated only when:
- It becomes too large.
- It has a different responsibility.
- Multiple features need it.


lib/

## app/

Application configuration.

Contains:

- app.dart
- router.dart
- theme/


## core/

Shared utilities.

Contains:

- constants
- utils
- extensions


## models/

Main data models.

Examples:

- user_model.dart
- villa_model.dart
- membership_model.dart
- expense_model.dart
- obligation_model.dart
- payment_model.dart
- audit_log_model.dart


Models should represent database entities.


## services/

Firebase communication layer.

Contains:

- auth_service.dart
- firestore_service.dart
- user_service.dart
- villa_service.dart
- ledger_service.dart


Services handle:
- Firebase Auth
- Firestore reads/writes
- Transactions


## repositories/

Business data access layer.

Contains:

- user_repository.dart
- villa_repository.dart
- ledger_repository.dart
- payment_repository.dart


Repositories combine service calls and prepare data for providers.


## providers/

Application state.

Contains:

- auth_provider.dart
- current_user_provider.dart
- villa_provider.dart
- balance_provider.dart


Providers should not contain UI code.


## features/

User-facing screens grouped by feature.


features/

auth/
- login
- authentication flow


profile/
- personal dashboard
- user information


villas/
- villa list
- create villa
- join villa
- villa switching


home/
- villa dashboard


people/
- member balances
- person details


ledger/
- expenses
- payments
- settlements


history/
- filtered activity history


settings/
- account settings
- theme settings


widgets/

Reusable UI components.

Examples:

- amount_display
- app_button
- cards
- dialogs


---

# Data Model Concept

## User

A person using the application.

Contains:

- name
- email
- phone
- profile data


A user can belong to many villas.


---

## Villa

A shared living group.

Contains:

- name
- owner
- members
- settings


Example:

Paramount Villa


---

## Membership

Represents relationship between user and villa.

Important because one person can have different roles.


Example:


Keshav + Paramount Villa

Role:
Admin


Keshav + Green Villa

Role:
Member


---

# Ledger System

Financial records are immutable.


Source of truth:

Expense

+

Obligations

+

Payments


Never store:

"Current balance = ₹5000"


Balance is always calculated.


---

# Expense Flow


Expense Created

↓

Generate Obligations

↓

Calculate Member Balances

↓

Payment Settlement

↓

Update Remaining Obligations


Example:


Jeetu pays WiFi ₹3000


System generates:

Keshav owes Jeetu ₹600

Vatsal owes Jeetu ₹600

...


---

# Payment System

Payments never delete obligations.

Payment changes remaining amount.


Payment states:

- Pending
- Confirmed
- Cancelled


Supports:

- Partial payment
- Full settlement


---

# Permissions


Roles:


Owner

- Manage villa
- Remove members
- Change permissions


Admin

- Manage expenses
- Approve corrections


Member

- Add expenses
- View allowed information
- Make payments


---

# Privacy Rules


Users should only see information they are allowed to see.


Examples:

A payment between User A and User B should not appear to User C.


Expense visibility:

Participants
+
Required villa administrators


---

# History System


No deletion.


Records can be:

- Active
- Voided


Corrections happen through:

- Edit with audit trail
- Void with reason


Audit logs store:

- Who changed
- What changed
- When changed


---

# Theme


Initial:

Dark mode only


Future:

Dark
Light
System


Theme should use centralized colors.

Never hardcode colors inside widgets.


---

# Development Rules


Do not over-split files.

Prefer:

expense_service.dart

over:

create_expense_service.dart
delete_expense_service.dart
update_expense_service.dart


Prefer:

ledger_provider.dart

over:

balance_provider.dart
payment_provider.dart
obligation_provider.dart

unless files become too large.


The goal is:

Easy to understand
Easy to modify
Easy for AI tools to maintain


---

# Current Development Order


Phase 1:
Application foundation

- Theme
- Router
- Shell


Phase 2:
Authentication

- Login
- User profile


Phase 3:
Villa system

- Create villa
- Join villa
- Switch villa
- Roles


Phase 4:
Ledger engine

- Expenses
- Obligations
- Payments
- Balance calculation


Phase 5:
UI refinement


Phase 6:
Security rules and production preparation