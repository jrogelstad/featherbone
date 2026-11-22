# Business date: intercepting "today"

Status: phase 1 and the demo loader built 2026-11-22 (Core 3.0.0-alpha.29); phase 2 open.
Unit tests pass in the cloud; nothing here has been run against a live server.

## Problem

The demo data is anchored at a fixed date (June 1, 2027; the dashboard says
"As of June 1, 2027"). Everything else in Featherbone uses the real clock.
Date fields default to today, revision pickers default to the revision
effective today, and "today" filters resolve against today. A demo user has to
remember to set every date forward, and when they forget the demo misbehaves
(for example the Product screen opens on revision A because revision B starts
2027-06-01).

## Decision

Add an optional **business date** to an instance and make the framework's
two clock functions honor it. It is a setting, not a fourth `mode`: `mode`
(prod/test/dev) drives the warning banner and `isDemo` already means an
expiring customer demo, so a "demo" mode would collide with both.

## Why intercepting "today" is nearly enough

Almost every business use of the clock already goes through two functions in
`common/core.js`, shared by client and server:

- `f.today()` returns the local date as `yyyy-mm-dd`. It is the default for
  every `date` property (`client/core.js` `formats.date.default`), the base
  for date filter options such as TODAY / THIS WEEK (`server/services/crud.js`,
  `server/services/tools.js`), and the default effective date in
  `server/services/currency.js`.
- `f.now(local)` returns the current datetime. It is the default for every
  `dateTime` property, and SupplyChain calls it for posted-on and sent-on
  stamps. (Correction to an earlier note: `f.now()` already exists; it is not
  new.)

SupplyChain calls `f.today()` or `f.now()` about 58 times and `new Date()`
about 13 times, so intercepting these two covers most of the demo problem
without touching module code.

## Design

1. **Setting.** One optional value per instance, `businessDate`
   (`yyyy-mm-dd`, empty means real time), kept in the instance settings
   (decided 2026-11-22), so it can be changed without a deploy and travels with
   the instance. `mode` reaches the client in the sign-in response
   (`f.currentUser()`); the business date travels the same way. It is a plain text
   property of `globalSettings` (not a date field, which would default to
   today), so it appears on the existing Global settings form and follows that
   form's authorization (an organization administrator or the instance super
   user).
2. **Prod refusal.** The settings save rejects a new business date when the
   instance mode is prod (or cannot be read). Clearing it, or saving the value
   already stored, is always allowed, so editing the address on a demo whose
   date was loaded by SQL still works. The demo database `demo` is itself in
   mode prod, so its date is set by the loader, not the screen; change its mode
   to test to edit it by hand.
3. **Clock functions.** `f.today()` returns `businessDate` when set. `f.now()`
   returns the business date with the real time of day, so ordering within a
   day stays correct. The client takes the value at sign-in. The server
   keeps it per request, not in a module global, because one Node process
   serves many instances: `server/business-date.js` holds it in an
   `AsyncLocalStorage` that `datasource.request` fills for every top-level
   request, and installs `f.businessDate` to read it. The value is read from the
   instance's settings row through its pool and held for 5 seconds, so a change
   needs no cache invalidation and shows on every node within that time.
4. **Remaining client sites.** Done: `f.baseCurrency` (`client/core.js`) and the
   dashboard's default as-of, its "Today" label and its recent-activity wording
   (`client/components/dashboard.js`) now use the business date. Left on the
   real clock on purpose: `createId`, the connection monitor, the dashboard's
   last-refreshed time and the date in an exported file's name.
5. **Banner.** `env-banner.js` shows "BUSINESS DATE June 1, 2027" in its own
   bar whenever the setting is on, in any mode, so nobody mistakes it for the
   real date. The client takes the value from the connect response, so a change
   reaches the browser at the next page load.
6. **Audit stamps stay real.** `created`, `updated`, session and lock times
   keep using the database clock. The business date never rewrites history.

## What is not covered, and the second phase

- **SQL clock.** Server code and triggers that call `now()` or `CURRENT_DATE`
  inside a statement bypass `f.today()`. Most of the ~100 sites in the
  framework are audit stamps and stay. The business ones need review, notably
  in SupplyChain: `design/do-roll-up-costs.js`,
  `design/do-update-proposed-costs.js`, `make/do-update-work-order-plan-status.js`,
  `sell/do-plan-sales-order-supply.js`, `sell/do-update-sales-order-plan-status.js`,
  `buy/do-post-purchase-order-receipt.js`. For these, prefer passing the date
  in as a parameter from `f.today()`; fall back to a SQL `business_date()`
  function only where a trigger has no JS caller.
- **Module code.** The ~13 SupplyChain `new Date()` sites are listed in
  phase 2 and each classified as business date or real time.

## Phases (phase 1 and 3 built)

1. Setting, prod refusal, `f.today()` / `f.now()`, sign-in delivery, banner,
   the client sites in item 4, and the dashboard as-of. Unit tests for both
   functions with and without the setting, and a test that the server refuses
   it in prod.
2. Audit the SQL sites above and the SupplyChain `new Date()` sites; convert
   the business ones.
3. Demo data and tooling (built): `teardrop-campers.sql` sets `businessDate` to
   the load anchor (2027-06-01 unless `featherbone.load_anchor` says otherwise)
   and prints it.

## Done when

- With `businessDate` set, a new quote, order or work order defaults to that
  date, revision pickers open on the revision effective on that date, and
  planning "today" agrees.
- The banner shows the date; clearing the setting restores real time.
- A prod-mode instance refuses the setting.
- Audit columns still carry real timestamps.

## Alternative considered

Shift all dates in the demo data at load time so the demo's "now" equals the
real today. Needs no framework change, but the data drifts stale daily and a
demo cannot be pinned to a date. Rejected as the primary path; reasonable as a
stopgap.
