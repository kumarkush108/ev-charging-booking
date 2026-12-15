# EV Charging Station Booking (Salesforce)

A small Salesforce app for booking EV charging slots. Drivers search available stations by city, pick a time slot, and book it. The platform blocks double bookings on the same station.

Built by Kush Kumar while moving from PHP/Laravel backend development (including EV charging APIs and portals) into Salesforce development.

## What it shows

| Skill | Where |
|---|---|
| Custom objects, fields, master-detail and lookup relationships | `objects/` |
| Apex trigger + handler pattern | `ChargingSessionTrigger`, `ChargingSessionTriggerHandler` |
| Bulk-safe SOQL with Maps (no queries in loops) | `ChargingSessionTriggerHandler` |
| Apex controller for LWC, user-mode security | `ChargingStationController` |
| Lightning Web Component with `@wire`, imperative Apex, toasts | `lwc/chargingStationFinder` |
| Apex unit tests (8 tests, 98% org coverage) | `ChargingSessionTest` |
| Permission set instead of profile changes | `permissionsets/EV_Charging_App` |

## Data model

```
Charging_Station__c  (Station Name, City, Connector Type, Price per kWh, Status)
        │ master-detail
        ▼
Charging_Session__c  (CS-0001…, Start Time, End Time, Status)
        │ lookup
        ▼
Contact  (Driver)
```

- **Charging Station**: `Status__c` is Available / Occupied / Offline. `Connector_Type__c` is CCS2 / Type 2 / CHAdeMO / GB/T.
- **Charging Session**: `Status__c` is Booked / Completed / Cancelled. Start and End Time are required.
- Master-detail means sessions inherit sharing from their station and are deleted with it.

## Business rule: no double booking

`ChargingSessionTrigger` (before insert, before update) calls `ChargingSessionTriggerHandler.preventOverlaps`:

1. Rejects any session whose End Time is not after its Start Time.
2. Collects the stations of all **Booked** sessions in the batch.
3. Runs **one** SOQL query for existing Booked sessions on those stations and groups them in a `Map<Id, List<Charging_Session__c>>`.
4. Two slots overlap when `newStart < existingEnd && newEnd > existingStart`. Back-to-back slots (10–11, 11–12) are allowed.
5. Accepted sessions are added to the map, so two overlapping sessions **in the same batch** are also caught.
6. On update, a record is never compared with its own saved version.

Cancelled and Completed sessions never block a booking.

## LWC: `chargingStationFinder`

- Search box filters available stations by city (waits 300 ms after typing before calling Apex).
- `lightning-datatable` with single-row selection.
- Start/End date-time inputs and a **Book Slot** button.
- Errors from the trigger (e.g. a clash) come back through `AuraHandledException` and show as a toast.
- After booking, `refreshApex` reloads the list.

## Security

- Controller is `with sharing`; SOQL uses `WITH USER_MODE` and DML uses `insert as user`, so object and field permissions are enforced.
- Access is granted through the **EV Charging App** permission set.

## Tests

`ChargingSessionTest` covers:

| Test | Checks |
|---|---|
| `overlappingBookingIsBlocked` | 10:30–11:30 fails when 10:00–11:00 is booked |
| `backToBackBookingIsAllowed` | 11:00–12:00 is fine after 10:00–11:00 |
| `overlapInsideSameBatchIsBlocked` | Two clashing records in one insert: first saves, second fails |
| `cancelledSessionDoesNotBlock` | Cancelled sessions free the slot |
| `endBeforeStartIsBlocked` | End before start fails |
| `updatingOwnTimesIsAllowed` | Extending your own booking does not clash with itself |
| `controllerReturnsOnlyAvailableStations` | Offline stations hidden; city filter works |
| `controllerBooksAndReportsClash` | Controller books, and returns the trigger's message on a clash |

Result in a Developer Edition org: **8/8 passing, 98% code coverage**.

One thing the tests caught: updating a session with its master-detail field still on the record failed in user mode, because a non-reparentable master-detail field can't be edited after insert. The fix is to update only the fields that changed.

## Deploy

Requires [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) and a Developer Edition org.

```bash
sf org login web --alias ev-dev
sf project deploy start --source-dir force-app --target-org ev-dev
sf org assign permset --name EV_Charging_App --target-org ev-dev
sf apex run test --class-names ChargingSessionTest --result-format human --code-coverage --target-org ev-dev
```

Load sample stations, then open the **EV Charging Booking** tab from the App Launcher:

```bash
sf apex run --file scripts/sample-data.apex --target-org ev-dev
```

## Ideas for next steps

- Flow or scheduled Apex to mark sessions Completed after End Time.
- Mark a station Occupied while a session is in progress.
- Experience Cloud page so drivers can book without a Salesforce licence.
