# FlatMaates — Google AI Studio Visual QA Audit

Target Device: **Motorola Moto G85 5G** (`ZA222M6CCT`, Android 16 / API 36, `1080x2400`)  
Reference: `Home_1.pdf` (34 screens) + Notifications Inbox & Preferences specs  
Build Tested: Signed Release APK `v1.0.0+1` (`com.flatmaates.flatmaates`)

| # | Screen | Visual Status | Functional Status | Notes |
|---|--------|---------------|-------------------|-------|
| 1 | Login | VERY CLOSE | PASS | Clean light surface, empty obscured password, `Sign In`, `Continue with Google` (deferred) |
| 2 | Register | VERY CLOSE | PASS | Matches Login/Onboarding visual language |
| 3 | Onboarding | EXACT | PASS | Welcome + 3-step `01 / 03` walkthrough cards and dot indicator |
| 4 | Dashboard (Home) | EXACT | PASS | Hero card, 4x2 quick actions, horizontal flatmate balances, personal summary, 4-month chart, recent activity |
| 5 | Shared Flat Ledger | EXACT | PASS | Search, category dropdown, status filter chips, `Approval Queue` & `+ Add Expense` |
| 6 | Add Expense | VERY CLOSE | PASS | Form fields, split method chips, member checklist, `Save Draft` & `Submit Expense` |
| 7 | Approval Queue | EXACT | PASS | Policy header, `Change Policy →`, status indicators, `Dispute` / `Reject` / `Approve` |
| 8 | Personal Ledger | EXACT | PASS | `Owed To Me` / `I Owe`, pair rows (`You ↔ Member`), isolated from shared ledger |
| 9 | Personal Entry | EXACT | PASS | 4-option segmented chips (`I Lent`, `I Borrowed`, `Partial Repay`, `Full Repay`) + form |
| 10 | Personal Repayment | VERY CLOSE | PASS | Preserves validation & confirmation dialog |
| 11 | Monthly Bills & Rent | EXACT | PASS | Category icon circles, status labels, `Manage` / `Meter Entry` / `Configure` + `Draft Bill`, `Payment History` |
| 12 | Settlements | EXACT | PASS | `Request` / `Pay via UPI`, settlement cards (`Verified`/`Unverified`), empty state |
| 13 | Members | EXACT | PASS | `Flatmates & Occupancy`, `Absence` / `Invite QR` / `+ Add`, member rows with balances |
| 14 | Member Profile | EXACT | PASS | Profile card, `Shared Balance` & `Personal With You`, `Absence / Exit` & `Member Statement` |
| 15 | Monthly Statements | EXACT | PASS | Month dropdown, `CSV` / `PDF`, summary cards, `Member Distribution`, `Email Settings` & `WhatsApp Share` |
| 16 | WhatsApp Share | EXACT | PASS | Monospace formatted preview, `Copy` & green `Share Now`, `Official WhatsApp Scope` banner |
| 17 | Email Settings | EXACT | PASS | `Auto-Email Monthly Statement`, dropdowns, `Backend Scheduler Required` banner |
| 18 | Notifications (Inbox) | EXACT | PASS | `Inbox (N)` / `Preferences` segmented control, `Read All`, `New ·` indigo prefix, deep links |
| 19 | Notifications (Preferences) | EXACT | PASS | 4-row checkbox card (`In-App Alerts`, `Mobile Push`, `Email Statements`, `WhatsApp Alerts`) |
| 20 | Analytics | EXACT | PASS | `Total Flat Spend`, `Variable Spend`, `Manage Category Budgets`, `Category Share`, `Paid vs Fair Share` |
| 21 | Budgets | EXACT | PASS | Category budget cards with live spend, limit, percentage, `Edit` dialog, progress bar |
| 22 | Expense Inbox (Detection) | VERY CLOSE | PASS | `Integration-Ready Sample Feed`, `Dismiss` / `Personal` / `Shared` actions |
| 23 | App Hub & Settings | EXACT | PASS | 3x4 module grid + `Appearance`, `Active Flat`, `Active Member`, `Currency & Language` |
| 24 | Admin Console | EXACT | PASS | Approval policy radio cards, `Save Policy`, `Audit Log` |
| 25 | Security | EXACT | PASS | 3 security architecture cards + signed-in account + `Sign Out` / `Settings` |
| 26 | Quick Action Sheet (`+`) | EXACT | PASS | 6 two-column action cards over dimmed backdrop |
| 27 | Switch Flat Sheet | EXACT | PASS | Active flat checkmark, `+ Create Flat`, `Join via Code` |
| 28 | All Mobile Screens Sheet | EXACT | PASS | 4 grouped sections of compact navigation chips |
