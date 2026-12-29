# Telemetry context (PostHog) — HCM field worker app

Shared context for the telemetry work. Read this first before coding, and update it after every decision.

- **Last updated:** 2026-12-20 (logout keeps the common properties: `reset()` sets them again, campaign dropped via `clearOnReset`); 2026-12-18 (PostHog Android pinned to 3.38.0 after an end-to-end check); 2026-12-17 (all TEMP force-sample code reverted; `analytics.id` removed everywhere: names come from `fieldName`/`label`/`heading`, page name or `page.field`); 2026-12-16 (module `analytics` block: upper-case `track` values, `actions` removed, no per-screen filter for modules); 2026-12-14 (Home File Complaint card tap `open_file_complaint`); 2026-12-13 (yellow sheet rows switched on: config opt-ins in 7 sample configs + Dart hooks; sheet column I "Tracked by (event)")
- **Discussion page (visual version):** https://claude.ai/artifact/CmRkwA4HTzz7sS533o1erh (private to the owner until shared)
- **Config team guide:** https://claude.ai/artifact/WNuY31xRFqcfNQgEHi2FPq
- **Requirements:** `UX Metrics - HCM` sheet → **APK Metrics** tab (83 metrics, grouped by the Approach column). Column G **Ready to build?** holds each row's status: Done · Dashboard only · Needs config · Small app change · New app feature · Not app data (local working copy, 2026-12-09)
- **Status page:** https://claude.ai/artifact/4vP3Aj41SzVxZJC57gYUYG (every row with what is still needed; private to the owner until shared)
- **Status legend:** ✅ Built · 🟢 Approved (design agreed, not coded) · 🟡 Open (needs a decision) · ⏸️ Deferred (decide at implementation) · 🔍 To check

> "Approved" means the design is agreed. Code is written only after a separate implementation plan is approved.
>
> **Decisions are not hard rules** (user, 2026-11-30). During implementation we use what works best and may change any decision here. When one changes, update it in place, note why in the decisions log, and tell the user.

---

## 1. Current state of the code

- **Branch:** `posthog`. Nothing of the telemetry work is committed except `3d2a7de70` (first package version) and `8325a7e98` (Android files); everything else is uncommitted (as of 2026-12-07 all work is staged, ready to commit).
- **Restore point:** local branch `posthog-backup-2026-12-01` = all work before the architecture refactor. Restore files with `git restore --source=posthog-backup-2026-12-01 --worktree -- .` (repo root).
- **Architecture refactor (2026-12-02):** done in steps 1–7; behaviour frozen by `packages/digit_telemetry_service/test/golden_journey_test.dart` + `test/golden/journey_events.txt` and by a device recording (`refactor/events_before.txt` in the session scratchpad). Step 8 (device before/after diff) pending.

(App paths are under `apps/health_campaign_field_worker_app/`.)

**TEMP code: all reverted 2026-12-07**
- ✅ Reverted 2026-12-17: `home.dart` `_kForceSamplePolioEnumeration` (Registration tile back to `if (schemaJsonRaw != null) {`) and `flow_navigation_utils.dart` `_kTempForceSampleModules` (STOCK, COMPLAINTS, MISSEDCHILDREN). Polio Enumeration and those modules now load the server FormConfig, which has no `analytics` block on `qa`, so nothing inside them is sent until the server configs get the blocks. No TEMP code is left in the tree.
- ✅ Reverted: `home.dart` `_kForceSamplePolioEnumeration` (the original `if (schemaJsonRaw != null)` line is restored in the Registration tile): Polio Enumeration opened from the bundled sample.
- ✅ Reverted: `lib/telemetry/telemetry_setup.dart` `_kForceTelemetryOn = true` (2026-12-01): skipped the MDMS `FIREBASE_CONFIG.enableAnalytics` switch, which is not set for `qa`. The app test "switch off or missing stops telemetry" passes again.
- ✅ Reverted: `packages/digit_telemetry_service/lib/src/screen_tracker.dart` `_debugLogEvent` (2026-12-01): debug builds printed `TELEMETRY_EVENT <name> <props>` for every event the tracker sent.
- ✅ Reverted: the 4 TEMP `analytics` blocks in the polio sample `.dart` (Download IDs footer, Skip & continue, GPS field and page buttons). `_kForceSampleAefi` was reverted earlier.
- Testing tracking now needs MDMS `HCM.APP_CONFIG.ENABLE_TELEMETRY: true` on the tenant (since 2026-12-09; `FIREBASE_CONFIG.enableAnalytics` is no longer used), plus the `analytics` config in the server FormConfig.

**Before release:** version bumps for `digit_telemetry_service`, `digit_flow_builder` and `digit_forms_engine` (CHANGELOGs have "Unreleased" entries); MDMS `HCM.APP_CONFIG.ENABLE_TELEMETRY: true` on each tenant that should send (plus the APP_CONFIG schema update if it rejects unknown fields); `analytics` blocks and `purpose` entries in the server `HOUSEHOLDSTRATEGY` FormConfig; device check of button taps.

---

## 2. Architecture in brief (after the 2026-12-02 refactor)

One front door: app code calls only `DigitTelemetry.instance` (no `BuildContext`). Page: https://claude.ai/artifact/5MeEdEqo2JiW2cmfBaXTHp

| Class | File | Job (does / does not) |
|---|---|---|
| `DigitTelemetry` (public) | `packages/digit_telemetry_service/lib/src/digit_telemetry.dart` | The only API: `initialize`, `start`/`stop`/`isEnabled`, `setSuperProperties`, `appPolicy`, `identify`/`reset`, `moduleOpened(module, moduleData)`, `routeObserver(resolve)`, `actionTapped`, `track`. No logic; delegates. Never throws |
| `ScreenTracker` (internal) | `.../src/screen_tracker.dart` | Module + policy, screen on top + params, time on screen (paused in background), one step per frame; sends `$screen`, `navigated`, `action` after the policy check. Does not talk to the tool or filter data |
| `TelemetrySender` (internal) | `.../src/telemetry_sender.dart` | Sends: on/off, remembers user + common properties until start, privacy filter (`clean()`), catches provider errors. Knows nothing about screens |
| `TelemetryRouteObserver` (internal; `TelemetryRoute`, `TelemetryRouteResolver` exported) | `.../src/telemetry_route_observer.dart` | Route changes → "screen shown" / "home shown" |
| `TrackingPolicy` | `.../src/tracking_policy.dart` | What may be sent: modules, capabilities (`SCREENS`, `NAVIGATION`, `BACK_NAVIGATION`, `TIME_ON_SCREEN`; APP only `CONNECTIVITY`), `screenContext`; `forModule(module, analyticsBlock)` (whole module, `screens` filter ignored); `fromJson` for the APP rules (keeps the screen filter); `tracksScreen` gates taps |
| `TelemetryEvents` | `.../src/telemetry_events.dart` | Catalog of every event name and property key |
| `TelemetryProvider` / `PosthogProvider` | `.../src/telemetry_provider.dart`, `.../src/providers/posthog_provider.dart` | Tool adapter; only file importing PostHog |
| `TelemetrySetup` (app) | `apps/.../lib/telemetry/telemetry_setup.dart` | All app wiring, used only at app start: `initialize` (PosthogProvider + common properties `tenant_id`, `app_env`, `app_version`), APP rules, flow-builder tap listener, `routeObserver()`, `onConfigLoaded` (switch + `app_started` once). Created in `main.dart`, given to `MainApplication` and `AppInitializationBloc` |
| Screen namer (app) | `apps/.../lib/telemetry/app_screen_resolver.dart` | Names routes from flow config: page name, `<form>/<page>` (honours `startPage`), `<form>/summary`, else route name; Home → `TelemetryRoute.home` |
| APP rules (app) | `apps/.../lib/telemetry/app_screen_policy.dart` | `appScreenPolicy` (`TrackingPolicy.fromJson`, module `APP`): `SCREENS`, `NAVIGATION`, `BACK_NAVIGATION`, `TIME_ON_SCREEN`, `CONNECTIVITY`; include `*`, exclude empty (also stops taps on an excluded screen) |
| Call sites (app) | `auth.dart:64,70` (`identify`/`reset`), `home.dart` (Registration tile ×2, Attendance) + `flow_navigation_utils.dart` ×2 (`DigitTelemetry.instance.moduleOpened`), `app.dart` (`telemetrySetup.routeObserver()`), `app_initialization.dart` (`telemetrySetup.onConfigLoaded`) | One-line calls |
| Tap hook (flow builder) | `packages/digit_flow_builder/lib/telemetry/flow_builder_events.dart` | `FlowBuilderEvents.onWidgetTap`, set by `TelemetrySetup`; unchanged by the refactor |

**Config placement (decided 2026-11-23):** tracking settings live inside each flow config as an optional `analytics` key (MDMS `HCM-ADMIN-CONSOLE.FormConfig` → `data.analytics`). Must stay backward compatible. No block = module not tracked. App-level events are coded in the app.

---

## 3. Event types

| # | Event type | PostHog event | Status |
|---|---|---|---|
| 1 | Screen viewed | `$screen` | ✅ Built (pilot: Enumeration); 🔍 device check pending |
| 2 | Navigation step | `navigated` | ✅ Built (pilot: Enumeration); to discuss |
| 3 | Button tap | `action` | 🟡 In review (see 3.2) |
| 4 | Form submitted | `form_submitted` | To discuss |
| 5 | Form error | `form_validation_failed` | To discuss |
| 6 | Flow start / finish | `flow_started` / `flow_completed` / `flow_exited` | To discuss |
| 7 | App events | sync, language, sharing, village, … | To discuss |

### 3.1 Screen viewed — ✅ built 2026-11-30 (🔍 device check pending)

**Turning a module on is config only** (user, 2026-11-30): add its `analytics` block (and any `screenContext` keys) to the module's flow config; no code change. Pilot: **Enumeration** (`HOUSEHOLDSTRATEGY`, Polio) only. AEFI and every other module send nothing until they get a block.

**Two kinds of screens, one event (`$screen`):**

| | Dynamic (flow config) | Static (Dart) |
|---|---|---|
| Examples | `searchBeneficiary`, `HOUSEHOLD/householdLocation`, `deliverySuccess` | `LanguageSelectionRoute`, `LoginRoute`, `HomeRoute`, `ProfileRoute` |
| Name | From config (see rules below) | Route name as is (decided) |
| `module` | Flow config opened from home, e.g. `REGISTRATION` | `APP`; the flow's module when opened from inside a flow (decided) |
| Turned on by | Module `analytics` block, `"SCREENS"` in `track` (whole module only, since 2026-12-16) | App rule in code (`appPolicy`) + MDMS kill switch (`APP_CONFIG.ENABLE_TELEMETRY`) |

**Screen name rules (dynamic)**

| Screen | Name | Example |
|---|---|---|
| TEMPLATE page | page name | `searchBeneficiary` |
| FORM flow, first page (drawn inside `FlowBuilderHomeRoute`) | `<form>/<first page>` | `AEFI_CREATE/aefiLocation` |
| Next form pages (`FormsRenderRoute`) | `<form>/<page>` | `HOUSEHOLD/householdDetails` |
| Form summary | `<form>/summary` | `AEFI_CREATE/summary` |

- How the renderer is chosen: every flow opens as `FlowBuilderHomeRoute` (`navigation_service.dart:286`); `ScreenBuilder` checks the flow's own `screenType` — `FORM` → forms engine (`screen_builder.dart:293`, `446`), `TEMPLATE` → layout renderer (`:344`). The NAVIGATION action's `type` does not choose the renderer.
- **Uniqueness:** unique inside a module. 10 names are shared by REGISTRATION and HOUSEHOLDSTRATEGY → always pair with `module`.
- **Popups/dialogs are not screens** → covered by button taps / app events.

**Which job a screen is doing (`screenContext`) — decided**
- Some screens serve two jobs: `HOUSEHOLD/*` (register vs edit), `RECORDSTOCK/*` + `stockSuccess` (receive, issue, return, damage, loss).
- The module block lists navigation keys to copy onto `$screen`: `"screenContext": [...]`. Only listed keys, only text/number/bool values (navigation data also holds `selectedIndividualName`, which `clean()` does not catch).
- REGISTRATION: new `purpose` key — `register_household` (Register button, `registration_flows.dart:2201`), `edit_household` (Edit Household, `~675`), plus the same buttons in SMC, bednet and polio configs.
- INVENTORY: existing `stockEntryType`. One `stockSuccess` screen split by `stockEntryType`. 🔍 The navigation to `stockSuccess` passes no data today (`manage_stock.dart ~1490`); check on a device that the key reaches it, else add it to that navigation's data.

**`purpose` rule, all modules — decided 2026-12-01**
- `purpose` is the one standard key for "why the user is on this screen", in every flow-config module. A module adds `"purpose"` to its `screenContext` and sets it on the NAVIGATION actions that open a shared screen.
- Values are `<verb>_<thing>`, and are listed here before use. Allowed today: `register_household`, `edit_household`, `reopen_closed_household`, `add_member`, `edit_member`, `record_delivery`, `record_redose` (both on `deliverySuccess`), `record_vaccinated_elsewhere`, `revisit_vaccinated_elsewhere` (`isRevisit` false / true). Expected later: `create_referral`, `edit_referral`.
- A module keeps its own key only when the app already has that value in navigation data, e.g. `stockEntryType` (stock). `screenContext` is a list, so a module can send both.
- Limits:
  - Only screens built from flow config get it. Dart-coded screens (CurrentBoundary, User Dashboard, Data Share, …) have no navigation data, so tagging one needs code.
  - Form pages pass it on to the next page (`forms_render.dart:767`), but the next flow gets it only if that NAVIGATION sets it again. One value per screen; the last button wins (e.g. edit member inside a reopened household shows `edit_member`).
  - Only `$screen` carries it, not `navigated` (`ScreenTracker._show` vs `_recordStep`), so a funnel starts on a `$screen` step.
  - Every way into a shared screen must set it. A missed button gives a blank `purpose`, not an error.

**Static screens: why nothing is sent today**
1. Observer is only on the logged-in router (`authenticated.dart:1254`); language + login are on the logged-out router (`app_router.dart:67–78`), whose only observer is the logging `AppRouterObserver` (`app.dart:558`).
2. Tracker drops screens when no module is open (historical: `navigation_tracker.dart`, now `screen_tracker.dart`).
3. Home sends no screen view (historical: `navigation_tracker.dart`, now `screen_tracker.dart`).

**Wrapper routes are skipped** (`UnauthenticatedRouteWrapper`, `AuthenticatedRouteWrapper`, `SurveyFormWrapperRoute`, `PeerToPeerWrapperRoute`): they only hold a nested router; the screens inside them are tracked because nested `AutoRouter`s inherit root observers (`inheritNavigatorObservers: true`, auto_route 9.3.0; no router in the app turns it off). Each router must get its own observer instance (`() => [ ... ]`), never one shared object.

**Pages opened with `Navigator.push`** (2026-12-03): tracked when the push names the page (`RouteSettings(name:)`); unnamed pages, dialogs and bottom sheets are ignored (`app_screen_resolver.dart`). Named: `DigitScannerRoute` (flow Scan button, Transit post), `AttendanceDigitScannerRoute`, `FaceVerificationRoute`, `CoWorkerFaceScanRoute`, `NonMobileFaceAttendanceRoute`, `FaceEnrollmentIntroRoute`. DB viewer stays unnamed on purpose.

**Step into a module** (2026-12-04, gap 10): opening a module from an APP screen (Home, `CurrentBoundaryRoute`) remembers that screen; when the module's first screen appears, one `navigated` (`forward`, with `seconds_on_screen`) is sent from it with `module: APP`, under the APP rules (`ScreenTracker._commit`). Not sent when switching from another module, or when Home is back before any module screen. Sent since gap 12 (2026-12-04) added `navigation`, `backNavigation` and `timeOnScreen` to the APP rules (`app_screen_policy.dart`).

**Entries that skip `navigateToFlowModule`** (they keep their own setup)

| Entry | Module | Why separate |
|---|---|---|
| `home.dart:2458` | `REGISTRATION` / `HOUSEHOLDSTRATEGY` (by `isPolio`) | Reads downloaded schema itself; always sets delivery-method scope |
| `home.dart:2471` | same, sample fallback | No schema downloaded |
| `home.dart:3053` | `ATTENDANCE` | Flows built into the app (`attendance_flows.dart`), not from the server |

Fix: call `DigitTelemetry.instance.moduleOpened(moduleKey, moduleData)` before each push (done; was `context.read<AppTelemetry>()` until 2026-12-02). Attendance's `analytics` block goes in `attendance_flows.dart`.

**Example events**
```json
{ "event": "$screen", "properties": { "$screen_name": "HOUSEHOLD/householdLocation",
  "module": "REGISTRATION", "screen": "HOUSEHOLD/householdLocation", "purpose": "edit_household",
  "tenant_id": "<tenant>", "app_env": "<env>", "app_version": "<x.y.z>" } }

{ "event": "$screen", "properties": { "$screen_name": "LoginRoute", "module": "APP", "screen": "LoginRoute" } }
```

**Dashboard:** Trends on `$screen` (breakdown `module` / `$screen_name` / `purpose`), User Paths for next screens. Row 2 Page Views, rows 3–10 success markers. Time on screen comes from `navigated.seconds_on_screen`, not `$screen`.

### 3.2 Button tap — ✅ built 2026-12-01 (config buttons, Enumeration only; 🔍 device check pending)

One event, `action`, per tracked tap. Sheet rows 15 (Engagement Rate) and 16–42 (old numbering; working copy: 17–52).

**Built (2026-12-01)**
- `digit_flow_builder/lib/telemetry/flow_builder_events.dart` (exported): `FlowBuilderEvents.widgetTapped(format, json)` → `onWidgetTap(FlowWidgetTap)` only when `analytics.track == true`; name = `fieldName` → `label` → `heading` (`analytics.id` removed 2026-12-17); `actionTypes` include conditional blocks; never throws. Called at the start of the tap in `button` (incl. popup footer buttons), `actionPopup`, `card`, `panelCard` (`primaryAction`/`secondaryAction` JSON), `menu_card`, `iconButton`, `qrScanner`. CHANGELOG under "Unreleased" (no version bump until the PostHog work is done).
- `TrackCapability.actions` (`"actions"` in `track`, master switch); `DigitTelemetry.instance.actionTapped(widget, widgetType:, actionTypes:, properties:)` (implemented in `ScreenTracker`) sends `action` for the current screen (keeps its params for `screenContext`); fixed properties never replace standard keys.
- `TelemetrySetup` sets `FlowBuilderEvents.onWidgetTap` → `DigitTelemetry.instance.actionTapped`.
- Enumeration config (`.dart` + `.json`): `"actions"` added to `analytics.track`; `"analytics": {"track": true}` on `registerBeneficiary`, `searchScanBeneficiaryButton`, `openMemberCard`, `addMemberButton`, `editIndividualButton`, `householdEditButton`, `redoseButton`, `unableToDeliverButton`, `recordCycle`; with `id`: `saveFilter` (Search filter popup) = `apply_search_filter`, `saveFilter` (Household Overview) + `saveFilter2` (Search) = `download_beneficiary_id`.
- Not yet: row 31 (`goForVaccinateButton`, confirmed 2026-12-09 as the row's button; not switched on yet); extras (Action opener, Vaccinated Elsewhere, View details, Skip & continue) to propose later; Dart buttons; other modules.

**Three kinds of buttons**

| Kind | Examples (rows) | How a tap is caught |
|---|---|---|
| A. Config buttons (flow builder) | Register Beneficiary 16, Scan Voucher 17, Open 19, Add Member 23, Deliver Intervention 26, Refer 33, File Complaint 34, stock cards 35–40, Insufficient-stock OK popup 32 | One callback `FlowBuilderEvents.onWidgetTap(widgetJson)` at the start of each widget's tap |
| B. Form page buttons (forms engine Next/Submit from `actionLabel`, `forms_render.dart:285`, `1213`) | Save Location 20, Save Household Details 21, Save Beneficiary 22 | 🟢 **B2 in practice since 2026-12-07** (forms-engine hook, page `analytics` block; see 3.2). Was: ~~B1 (decided 2026-11-30):~~ count the outcomes (see below) |
| C. Static Dart buttons | Sync, language, Share/Receive, village | One line of code per button; mostly App events (type 7) |

**Decided**
- **Off unless switched on:** a config button is tracked only with `"analytics": { "track": true }` on the widget. No block or `"track": false` = not tracked. Every button the sheet needs gets the block in every campaign config that has it; new buttons are not tracked until the block is added.
- **Widgets that count:** buttons, cards, menu cards, panel-card actions, icon buttons, scanner results. Not input changes (date, toggle, select, signature).
- **More widgets (2026-12-03):** add the tap hook to `selectButton` (it is a button that runs actions / opens a popup, not a select input) and `filter` (the button that opens filters). Not tracked: `signatureCapture` (input), `backLink` (already counted by `navigated` with `direction: back`), `expandable` (show more/less, runs no actions), applied filter chips (removing a chip is a filter change). ✅ Built 2026-12-03 (`select_button_widget.dart`, `filter_widget.dart`, CHANGELOG Unreleased; no config opts in yet). Note: Polio Search opens its filter with an `actionPopup` (`filterPopUp`), which already supports tracking.
- **Taps carry the screen's task detail:** the same `screenContext` keys as `$screen` (`purpose`, `stockEntryType`).
- ~~**Master switch (2026-12-01):** `"actions"` in the module's `analytics.track` must be present for any of its buttons to be sent~~ — **replaced 2026-12-16:** no `track` value for taps. A tap is sent when the widget has `"analytics": {"track": true}` and the module's `analytics` block is enabled (no block or `"enabled": false` = no taps). APP (Dart) taps are sent whenever the APP rules track the screen.

**How one tap is decided (2026-12-16):** module `analytics` block present with `"enabled": true` → widget `analytics.track == true` → name = `fieldName` → `label` → `heading` (labels are localization keys, same in every language; form pages: page name, form fields: `page.field`; `analytics.id` removed 2026-12-17) → add `screenContext` keys + fixed `analytics.properties` → send `action`.

```json
{ "fieldName": "registerBeneficiary", "analytics": { "track": true } }
{ "fieldName": "clearFilter2",
  "analytics": { "track": true, "properties": { "id_pool": "low" } } }
```

**Where the callback goes** (once per tap, before actions; never per action)

| How actions run | Widgets | Where |
|---|---|---|
| Shared `executeActions` | button | `resolved_flow_widget.dart:295`, `button_widget.dart:62` |
| `resolveAction` → `onAction` (per action) | card, panel card, menu card | `card_widget.dart:131`, `panel_card_widget.dart:89`, `menu_card_widget.dart` |
| `ActionHandler` directly | icon button, QR scanner | `icon_button_widget.dart:153`, `qr_scanner_widget.dart:106` |

`digit_flow_builder` is published: version bump + CHANGELOG. App bridge (new `lib/telemetry/telemetry_bridge.dart`) reads module/screen from the tracker; popup buttons report the page under the popup.

```json
{ "event": "action", "properties": { "module": "INVENTORY", "screen": "stockSuccess",
  "widget": "viewTransaction", "widget_type": "button", "action_types": "NAVIGATION",
  "stockEntryType": "DAMAGED" } }
```
`action_types` is joined text (`clean()` drops lists).

**Dashboard:** one saved Action per sheet row (e.g. `action` where `widget = registerBeneficiary`); Trends counts / unique users; breakdown by `purpose` / `stockEntryType`. Row 15: taps per user or per flow.

**🟢 Form page buttons (kind B): B2 built (2026-12-07); B1 was chosen on 2026-11-30**

**Now (2026-12-07, commit `55227cc39`):** the forms engine reports its own page buttons (Next, Submit, secondary, popup buttons, tabs) and field buttons (GPS, scanner) through `FormsEngineEvents.onTap`, when the page or field config has `"analytics": {"track": true}` (optional `buttons` filter). The name is the page name or `page.field`. This is B2 below; the B1 text is kept as history.

The forms engine draws each form page's Save/Next button itself from `actionLabel` (`forms_render.dart:285`, `1213`), with no `onAction`, so the flow-builder callback never sees it. A tap ends one of two ways: valid → next page opens; invalid → errors shown.

| | B1: derive from other events | B2: forms-engine hook |
|---|---|---|
| How | taps = `navigated` forward from the page (or `form_submitted` on the last page) + `form_validation_failed` on the page (e.g. 8 + 2 = 10) | new callback at the button sends `action` with `widget: "HOUSEHOLD/householdLocation:next"` |
| Code | one "validation failed" callback in `digit_forms_engine` — needed for event type 5 anyway (**corrected 2026-11-30**: validation runs inside the forms engine, `forms_render.dart:419, 434, 1263`) | tap callback in `digit_forms_engine` (version bump + CHANGELOG) **plus** the same validation callback for event type 5 |
| Config | none | form **page** needs its own `analytics` block (off unless switched on) |
| Dashboard | formula A + B; depends on event type 5 (Form error) | one simple count, same as other buttons |

**Decision (2026-11-30): B1.** Earlier the same day it was deferred to implementation; the user then chose B1 after a detailed explanation.
- Every tap ends in one outcome (`forms_render.dart:291–440`, `1219–1365`): ① blocked by errors → `form_validation_failed`; ② next page → `navigated` forward; ③ last page → `form_submitted`.
- Dashboard: Trends formula A + B per button.
- **Requirement for event type 5:** `form_validation_failed` fires once per blocked tap (list the fields in one event), not once per wrong field.
- Rapid second taps are ignored by the forms engine (`_isSubmitting`), so they aren't counted.
- Rows 43–46 use the same method if the sheet's author confirms they mean Submit clicks.

### 3.3 Save result (record saved / failed) — 🟢 approach decided

Answers "was the record really saved on the phone?" for every flow-builder save (household created, delivery task, referral, complaint, stock …). Feeds rows 3/5 (household created), 43, and failure rates. Level = saved on the phone; server acceptance comes later with sync App events (type 7). Nothing built.

**Why not success-screen views or `form_submitted`:** save failures are invisible today.
- Registry catches any action error, logs it, returns old data; the next action (NAVIGATION) still runs — `action_executor_registry.dart:131–151`.
- Config `onError` (SHOW_TOAST) on FETCH_TRANSFORMER_CONFIG / CREATE_EVENT / UPDATE_EVENT is never read; only `OPEN_SCANNER` reads `onError`.
- Transformer fails → no entities → CREATE_EVENT returns quietly (`crud_executor.dart:44–47`) → success screen anyway.
- Default CREATE_EVENT is fire-and-forget into CrudBloc (`crud_executor.dart:111`; result in `crud_bloc.dart:79/81`).
- `householdOverview` is reached ~7 ways (new, edit ×2, Open, add member, delivery success, UTD/VE, every back return), so views ≠ creations.

**Hooks (decided)**
1. **CREATE_EVENT / UPDATE_EVENT executors** (`crud_executor.dart`) → `record_saved` / `record_save_failed`, one per save action, only when the action has `"analytics": { "track": true }`. (First decided as `DigitCrudService`; moved to the executors 2026-11-30 because per-action config (option C) is only visible to the executor.) Paths: `awaitCreate` (`crud_executor.dart:100`) and UPDATE_EVENT (`crud_executor.dart:453`) await the write → try/catch; default create (`crud_executor.dart:112`, fire-and-forget into CrudBloc) → watch the bloc's next `CrudStatePersisted` / `CrudStateError` without blocking. 🔍 At implementation: check that two saves on the same CrudBloc can't resolve each other's result.
2. Registry `catch` + CREATE_EVENT "nothing to save" → `flow_action_failed` with `action_type`. Details designed with event type 5.
- App bridge adds `module`/`screen` from the tracker. Send `error_type` (exception class) only, never the message.

```json
{ "event": "record_saved", "properties": { "module": "REGISTRATION", "screen": "HOUSEHOLD/beneficiaryDetails",
  "form": "HOUSEHOLD", "operation": "create",
  "record_types": "HouseholdModel,IndividualModel,HouseholdMemberModel,ProjectBeneficiaryModel",
  "record_count": 4, "purpose": "register_household" } }
{ "event": "record_save_failed", "properties": { "...same...": "", "error_type": "DatabaseException" } }
```

**Config (decided 2026-11-30): option C — per save action, off unless switched on**
```json
{ "actionType": "CREATE_EVENT",
  "properties": { "analytics": { "track": true } } }
```
- No block or `"track": false` = not recorded (same rule as buttons). ~~Optional `id` → sent as `save_id`~~ — dropped 2026-12-17 (no `analytics.id` anywhere).
- Module block needs `"saves"` in `track` only if the Button tap master-switch idea (#5) is kept.
- Add the block to every save the sheet needs, in every campaign config; new forms aren't recorded until added.
- Rejected: A (module on/off) and B (module + form filter).

**Dashboard:** households created = `record_saved`, `operation = create`, `record_types` contains `HouseholdModel`; failed = `record_save_failed` same filters; failure rate = failed ÷ (saved + failed); other records by `record_types`.

**Checked 2026-11-30: no background writes inflate `record_saved`**
- Only callers of the write methods: CREATE_EVENT / UPDATE_EVENT executors (`crud_executor.dart:100, 112, 453`). No delete callers.
- Every CrudBloc uses `CrudBlocSingleton().crudService` = `DigitCrudService` (`flow_builder_home_page.dart:104–108`; built in `flow_navigation_utils.dart:87`, `home.dart:2330, 2960`).
- All 184 CREATE_EVENT / UPDATE_EVENT uses in sample configs + MDMS JSON sit under an `onAction` (form submit, footer button, popup button, widget button). None in page-load actions. Search/download don't write through this service.
- Side-effect write: SMC search "Open" on a household with no project beneficiary creates `ProjectBeneficiaryModel` (`registration_smc_flows.dart:2343–2377`) → `record_saved` with no `form`, `screen = searchBeneficiary`; doesn't affect household counts.
- One submit can send two events if it runs two write actions (e.g. HF referral update + create) → count creations with `operation = create`.
- Not covered (accepted): static Dart screens and app executors writing via repositories directly (e.g. `UPDATE_IDENTIFIER_STATUS`).

---

## 4. Planned changes — checklist

Tick each box when coded and verified. ☑️ = coded + unit tests pass, device check pending.

**Static screens**
- [x] ☑️ #1 Telemetry observer on the root router (`app.dart:558`); remove it from `authenticated.dart:1254`
- [x] ☑️ #2 Skip the 4 wrapper routes (`app_screen_resolver.dart`)
- [x] ☑️ #3 Screens outside a flow get `module: "APP"` and their own rules `appPolicy` (`navigation_tracker.dart`)
- [x] ☑️ #4 Home sends its own `$screen` (`navigation_tracker.dart`)
- [x] ☑️ #5 Static include/exclude list — `lib/telemetry/app_screen_policy.dart` (include `*`, exclude empty), set in `main.dart`

**Flow and form screens**
- [x] ☑️ #6 Module start reads the `analytics` block — `AppTelemetry.moduleOpened(moduleKey, moduleData)` (`lib/telemetry/app_telemetry.dart`); used in `flow_navigation_utils.dart` (both branches)
- [x] ☑️ #7 Call it before the pushes at `home.dart:2458`, `2471`, `3053`
- [x] ☑️ #8 Remove TEMP AEFI-only policy (`main.dart:123–133`)
- [x] ☑️ #9 Name a form opened at a later page by the page actually shown (`startPage`, e.g. `hf_referral.dart:124`) (`app_screen_resolver.dart`)

**Which job a screen is doing**
- [x] ☑️ #10 `screenContext` in `tracking_policy.dart`; resolver passes route `navigationParams`; tracker copies listed keys onto `$screen`

**Config**
- [x] ☑️ #11 `analytics` block — **Enumeration only** (`polio_household_strategy.dart` + `.json`, `screenContext: ["purpose"]`). Other modules later, config only (REGISTRATION/SMC/bednet `purpose`, INVENTORY `stockEntryType`, Attendance in `attendance_flows.dart`). Server FormConfig: follow-up
- [x] ☑️ #12 `purpose` on the 4 HOUSEHOLD navigations of Enumeration (`.dart` + `.json`): `edit_household`, `reopen_closed_household`, `register_household` ×2 (Register button, "Skip & continue" in the low-ID popup). 2026-12-01: plus the 3 ADD_MEMBER navigations: `edit_member` (Edit button), `add_member` ×2 (Add member buttons); the 3 `deliverySuccess` navigations: `record_delivery` ×2 (DELIVERY), `record_redose` (REDOSE); the 2 VACCINATED_ELSEWHERE navigations: `record_vaccinated_elsewhere`, `revisit_vaccinated_elsewhere`. Other registration configs later

**Tests**
- [x] ☑️ #13 Tests in `packages/digit_telemetry_service/test/`: APP module, Home, wrappers, static list, `screenContext`, `startPage`

**Safety net**
- [x] ☑️ #14 Flow screen with no module open → not sent (never `APP`) + debug warning. Resolver marks flow/form routes `isFlowScreen: true` (new optional flag on `TelemetryRoute.screen`); check in `_commit`; one test. Build together with #3. Until #7 lands, the warning prints for Registration/Delivery and Attendance in debug.

**To check**
- [x] ✅ #15 Forms engine sorts pages by `order` (`digit_forms_engine/.../forms.dart:92`) — same as the resolver; no change

---

## 5. Decisions log

| Date | Decision |
|---|---|
| 2026-11-23 | Tracking settings live inside flow configs as optional `analytics` key; backward compatible |
| 2026-11-29 | UX Metrics sheet: rows 10, 11, 13 → Screen view; row 50 → Button tap + Flow start; rows regrouped by Approach |
| 2026-11-29 | Static screen names = route names (for now) |
| 2026-11-29 | Static screens `module: APP`; the flow's module when opened from inside a flow |
| 2026-11-29 | Wrapper routes skipped; screens inside them tracked |
| 2026-11-29 | Shared screens carry their job via `screenContext`: `purpose` (household), `stockEntryType` (stock, one `stockSuccess`) |
| 2026-11-29 | Pre-login screens should link to the user after login (confirm by test) |
| 2026-11-29 | Entries skipping `navigateToFlowModule` keep their setup; add `startTelemetryModule` only |
| 2026-11-29 | Screen viewed planned changes #1–14 approved (design) |
| 2026-11-29 | Button tap: widgets that count = buttons, cards, menu cards, panel-card actions, icon buttons, scanner (not input changes) |
| 2026-11-29 | Button tap: taps carry the screen's `screenContext` keys |
| 2026-11-29 | Button tap: per-button on/off from config, **off unless switched on** (`"analytics": { "track": true }`) |
| 2026-11-30 | Button tap: form page buttons B1 vs B2 **deferred to implementation**; remind the user before coding (see 3.2) |
| 2026-11-30 | Button tap: form page buttons → **B1** (count outcomes: `navigated` forward / `form_submitted` + `form_validation_failed`); replaces the deferral |
| 2026-11-30 | Save result: hook in `DigitCrudService` (`record_saved` / `record_save_failed`) (see 3.3) |
| 2026-11-30 | Save result: also `flow_action_failed` for failures before the write; detailed with event type 5 |
| 2026-11-30 | Save result: server-side acceptance handled later with sync App events (type 7) |
| 2026-11-30 | Save result: static Dart screens covered only if a sheet metric needs one |
| 2026-11-30 | Save result config: **C, per save action, off unless switched on** (`"analytics": { "track": true, "id": … }` on CREATE_EVENT/UPDATE_EVENT); hook therefore moves from `DigitCrudService` to the save executors |
| 2026-11-30 | Screen viewed implementation plan approved; static screens = every routed screen minus an (empty) exclude list; telemetry off until the app config loads; module blocks track all four capabilities; APP tracks screens only |
| 2026-11-30 | Enabling another module must be a config change only → config blocks added for **Enumeration (`HOUSEHOLDSTRATEGY`) only**, replacing the AEFI pilot; other modules later by config |
| 2026-11-30 | `purpose` values: `register_household`, `edit_household`, `reopen_closed_household` (edit of a closed household) |
| 2026-11-30 | Testing: Polio Enumeration forced to the bundled sample config (TEMP) until the server FormConfig has the `analytics` block |
| 2026-11-30 | App-side helpers with state (switch, `app_started`, module start) grouped in one injected `AppTelemetry` object instead of top-level functions; resolver and APP policy stay top-level (no state) |
| 2026-11-30 | Package API: single `NavigationTracker.policy` replaced by `appPolicy` + per-module `moduleOpened(module, policy:)`; `TelemetryRoute.home(key)`; `TelemetryRoute.screen(key, isFlowScreen:, params:)` |
| 2026-12-01 | `purpose` is the standard "screen job" key for all flow-config modules; values `<verb>_<thing>`, listed in 3.1 before use; module-specific keys only where the value already exists (`stockEntryType`). Enumeration ADD_MEMBER navigations now set `add_member` ×2 / `edit_member` (`.dart` + `.json`; device check pending) |
| 2026-12-01 | Enumeration audit: `purpose` added for `deliverySuccess` (delivery vs redose) and VACCINATED_ELSEWHERE (first visit vs revisit). Deferred by the user: QR scanner not tracked, Household Overview header Back pushes Search (recorded forward), CurrentBoundary module mismatch (see 6) |
| 2026-12-01 | Button tap is next (before Save result); `"actions"` in the module `track` list is the master switch for taps |
| 2026-12-01 | Button tap built for flow-builder config buttons; Enumeration switched on for 12 widgets (sheet rows 19–22, 28–30, 32, 33, 35, 52); popup buttons report the page under the popup; no package version bumps until the PostHog work is done |
| 2026-12-02 | Architecture refactor approved (page https://claude.ai/artifact/5MeEdEqo2JiW2cmfBaXTHp): one front door `DigitTelemetry.instance` (facade, name kept); `NavigationTracker` → `ScreenTracker` (internal); sender body → `TelemetrySender` (internal); `TelemetryEvents` catalog; route observer in its own file; app `AppTelemetry` → `TelemetrySetup` used only at app start (replaces the 2026-11-30 injected-object decision: callers must not need a BuildContext); refactor before any new event. Behaviour must stay identical (golden journey test + device before/after diff); restore point branch `posthog-backup-2026-12-01` |
| 2026-12-03 | Tap capability: `selectButton` and `filter` get the tap hook; `signatureCapture`, `backLink`, `expandable`, applied filter chips stay untracked. Corrects the 2026-11-29 note that listed "select" as an input |
| 2026-12-01 | TEMP `_kForceTelemetryOn` in `app_telemetry.dart`: telemetry starts without the MDMS `enableAnalytics` switch (not set on `qa`); the MDMS switch is requested only when the app telemetry is ready. Revert before PR (reverted 2026-12-07) |
| 2026-12-03 | Capability gaps that need code: fix 1–6 (plain-push screens), 10 (step into a module), 12 (APP steps); not needed: DB viewer, in-screen tabs, popups as screens, same screen twice. Tracker: https://claude.ai/artifact/TkAmZM4bh3bBg4qg9mBSKi |
| 2026-12-04 | Step into a module (gap 10) is sent with `module: APP` under the APP rules, not the module's (user) |
| 2026-12-04 | APP rules also send forward and back steps and time on screen (gap 12); this also turns on the gap 10 entry step |
| 2026-12-07 | All TEMP test code reverted (force-on, force-sample, event logging, 4 test-only `analytics` blocks). The config team guide (https://claude.ai/artifact/WNuY31xRFqcfNQgEHi2FPq) is the reference for enabling analytics from config |
| 2026-12-09 | Row 31 "Deliver Intervention" (Polio) = vaccinate only = `goForVaccinateButton` ("Go for vaccinate", member action popup on `householdOverview`); not Vaccinated Elsewhere; row 35 stays `recordCycle` (user) |
| 2026-12-09 | For now the success screen marks a successful creation: rows 69 and 71 are funnels ending at `navigated` `HOUSEHOLD/beneficiaryDetails` → `householdOverview` (the rows 3/5 marker); no `record_saved` needed for them. A failed save still shows the success screen, so these rates can read slightly high (user) |
| 2026-12-09 | Rows 59 and 61 are PostHog funnels with any start and any later end in a module (time to convert, drop-off); they count users or sessions, not attempts. Row 60 still needs a failure event. Row 82 needs the picked filter values (new app feature) |
| 2026-12-09 | Sheet column G "Done?" replaced by "Ready to build?", one status per row: Done 22, Dashboard only 5, Needs config 36, Small app change 15, New app feature 3, Not app data 2 (user) |
| 2026-12-09 | Telemetry on/off moved from `HCM.FIREBASE_CONFIG.enableAnalytics` to a new field `HCM.APP_CONFIG.ENABLE_TELEMETRY` (missing = off, no fallback). Reason: `enableAnalytics` (added 2024) was never read by any code and its intent is unknown. Same pattern as `BOUNDARY_LAST_LEVEL_MAX_SELECTION`. `enableAnalytics` stays in the model, unused (user) |
| 2026-12-10 | Enumeration sample (`.dart` + `.json`): 6 more tracked taps — `beneficiaryIdMinCheck` (`open_download_beneficiary_ids`), its Skip `clearFilter2` (`skip_download_beneficiary_ids`), `latLng` field (`household_gps`: `gps_capture`, `gps_save`), and page buttons of HOUSEHOLD `beneficiaryLocation`, `householdDetails`, `beneficiaryDetails`. Not added: the second `beneficiaryIdMinCheck` and ADD_MEMBER `beneficiaryDetails`. Server FormConfig on `qa` still has no `analytics` (user) |
| 2026-12-10 | Connectivity events (built, no timer): `offline` at the exact drop (no Wi-Fi/mobile), `online` only after an `offline`, with `network_type` (`wifi`/`mobile`) and `offline_seconds` worked out in the app; short drops are sent too (filter `offline_seconds` on the dashboard). Switched on by `connectivity` in the APP rules (`TrackCapability.connectivity`); listener in `TelemetrySetup` (`connectivity_plus`). Drop time is in memory only: if the app is closed during an outage, no `online` follows (saving it was offered, not chosen). Wi-Fi without internet counts as online, as for sync (user) |
| 2026-12-10 | `connectivity` (`online`/`offline`) on every event as a common property: set at app start from `Connectivity().checkConnectivity()` (1 s limit; unknown until the first change if it fails) and updated by the connectivity listener before `offline`/`online` are sent. Same `connectivity` APP rule; set even before telemetry starts (the sender keeps it). Wi-Fi without internet counts as online (user) |
| 2026-12-10 | `campaign_number` (project `referenceID`) and `campaign_type` (project `projectType`, else `additionalDetails.projectType.code`) on every event as common properties: set by `ProjectBloc.onChange` when the selected project changes (init clears it first, so login and app restart set them again; switching campaign overwrites). Built by `TelemetrySetup.campaignProperties`; empty values left out. Not gated by an APP rule (like `tenant_id`). Events before a campaign is selected don't have them (user) |
| 2026-12-13 | Sheet "APK Metrics": light yellow = doable with config or a Dart hook on existing capability, green = verified done (never touch); column I "Tracked by (event)" names the event. Yellow rows switched on (sample configs only; server FormConfigs need the same as a follow-up): **Polio** (`.dart` + `.json`) `goForVaccinateButton` (`deliver_intervention`), page analytics on `DELIVERY/DeliveryDetails`, `UNABLETODELIVER/unableToDeliver`; **module blocks** in SMC + Bednet `REGISTRATION`, `INVENTORY` (`screenContext: ["stockEntryType"]`), `COMPLAINTS`, `CLOSEDHOUSEHOLD`; SMC page analytics on `DELIVERY/DeliveryChecklist`, `CHECKLIST/eligibilityChecklist`, `REFER_BENEFICIARY/referBeneficiary`; `insufficient_stock_ok` (SMC + Bednet popup button); Inventory taps `record_stock_receipt`/`_issued`/`_damaged`/`_loss`/`_less_excess`, `view_transactions`, `issue_or_return_next`; Complaints `file_complaint`. **Dart hooks** (`actionTapped`): `open_close_household` (Polio tile: `open_missed_children`), `sync_data`, `sync_completed_close`, `sync_nothing_pending_close` (home.dart), `select_language` with `language` (language screen + drawer), `download_beneficiary_ids`. New event `data_share_completed` with `direction` `send`/`receive` (`TelemetryEvents`), sent via `track` when the share succeeds (not gated by APP rules). Row 55 Refer = the auto-redirect `CHECKLIST/eligibilityChecklist` → `REFER_BENEFICIARY/referBeneficiary` (navigated); row 76 Return = `issue_or_return_next` tap + `stockEntryType` on the next screen; row 26 = HOUSEHOLD last-page Submit (`beneficiaryDetails`, already tracked); row 71 already sent by the module entry step (user) |
| 2026-12-14 | Row 64 File Complaint covers two buttons: the **Home card** (Dart hook `actionTapped('open_file_complaint', widgetType: 'card')` in home.dart, APP rules) and the **Complaint Inbox** button (config `file_complaint`, needs the COMPLAINTS `analytics` block in the server FormConfig). Found because a device test showed only `HomeRoute → CurrentBoundaryRoute` for the card tap and nothing from inside COMPLAINTS (server config has no block). Sheet I64 updated. |
| 2026-12-14 | **Every Home card is tracked in one place:** `HomeItemCard` (`lib/widgets/home/home_item_card.dart`) sends `actionTapped(analyticsId ?? label, widgetType: 'card')` before `onPressed` (APP rules; a disabled card sends nothing; a card without `analyticsId` falls back to its label key, so new cards are tracked too). All 20 cards in home.dart have an `analyticsId`: `open_file_complaint`, `open_dashboard`, `open_beneficiaries`, `open_close_household` (Polio: `open_missed_children`), `open_lqa_data_collection`, `open_inside_monitoring`, `open_manage_stock` (row 71), `open_stock_reconciliation`, `open_my_survey_forms`, `sync_data`, `sync_stock_data`, `open_beneficiary_referral`, `open_report_aefi`, `open_view_reports`, `open_manage_attendance`, `open_db`, `open_data_share`, `open_beneficiary_id`, `open_outside_household_vaccination`, `open_transit_post`. The four per-card `actionTapped` calls (`open_file_complaint`, `open_close_household`/`open_missed_children`, `sync_data`, `open_data_share`) were removed (uncommitted) so no tap is sent twice; their names are unchanged. |
| 2026-12-14 | **Superseded the row above (same day, user's decision): Home cards are named by their label key, no `analyticsId`.** `HomeItemCard` sends `actionTapped(label, widgetType: 'card')`; the `analyticsId` field and the 20 ids in home.dart were removed (uncommitted). New names, e.g. `HOME_MANAGE_STOCK_LABEL` (was `open_manage_stock`), `HOME_FILE_COMPLAINT` (`open_file_complaint`), `HOME_CLOSE_HOUSEHOLD_LABEL` / `HOME_POLIO_MISSED_CHILDREN_LABEL` (`open_close_household` / `open_missed_children`), `HOME_SYNC_DATA_LABEL` (`sync_data`), `HOME_DATA_SHARE_LABEL` (`open_data_share`). The Beneficiaries card sends `HOME_BENEFICIARY_LABEL`, or `HOME_POLIO_REGISTRATION_LABEL` on Polio (filter by `campaign_type` or combine both). Ids stay for config widgets and other Dart taps (analysis: dropping them there causes clashes such as `saveFilter`, split counts and wording-dependent names). Sheet I64 and the sign-off page updated. |

| 2026-12-16 | **Module `analytics` block simplified (team discussion):** (1) `actions` removed from `track` (`TrackCapability.actions` commented out): a button is tracked only by its own `"analytics": {"track": true}`, and only when the module block is `"enabled": true`; `enabled` controls every kind of event for the module (user). Plan A: `actions` also removed from the APP rules, so Dart `actionTapped` taps are sent whenever the APP rules track the screen. (2) `track` values are upper case like other enum values in flow configs (`SCREENS`, `NAVIGATION`, `BACK_NAVIGATION`, `TIME_ON_SCREEN`; APP only `CONNECTIVITY`); no fallback for lower case (nothing in production). (3) Screens, navigation, back navigation and time on screen are on/off for the whole module only: `forModule` ignores a `screens` filter; APP rules keep their code-only filter (`fromJson`). Updated: 7 sample `.dart` configs + 2 MDMS JSON, package + app tests, golden file (+2 APP taps), README, CHANGELOG |
| 2026-12-17 | **`analytics.id` removed everywhere** (user): an `id` would also need console support. `FlowBuilderEvents` and `FormsEngineEvents` no longer read it (line commented out); tap names are `fieldName` → `label` → `heading` (flow builder), the page name (form page buttons) or `page.field` (form field buttons). All `id`s deleted from the sample `.dart` configs and the polio MDMS JSON (household + stock); Save result `save_id` dropped from the design. New names, e.g. `apply_search_filter` → `saveFilter`, `download_beneficiary_id` → `saveFilter` / `saveFilter2`, `add_member` → `beneficiaryDetails`, `household_gps` → `beneficiaryLocation.latLng`, `insufficient_stock_ok` → `closePopUp`, `file_complaint` → `fileComplaint`, Manage stock cards → their label/heading keys. Same-name taps are told apart by `module` + `screen` (sent with every tap). UX sheet column I and the sign-off page still use the old names |
| 2026-12-17 | Form page buttons: the log above says **B1** (2026-11-30), but the forms-engine hook (**B2**) was built on 2026-12-07 (`55227cc39`) and is what the configs use (page-level `analytics` blocks). Section 3.2 and the button table now say B2; B1 kept as history |
| 2026-12-17 | All TEMP code reverted (user): `_kForceSamplePolioEnumeration` (home.dart) and `_kTempForceSampleModules` (flow_navigation_utils.dart). Device tests inside HOUSEHOLDSTRATEGY, STOCK, COMPLAINTS and MISSEDCHILDREN now need the `analytics` blocks in the server FormConfigs |
| 2026-12-18 | **PostHog Android pinned to 3.38.0** (`android/build.gradle`, user). 3.14.1 sent events from an earlier session only once at setup, so they waited for an online restart. 3.36.1 loads them into the live queue and 3.38.0 flushes it when the network returns. 3.38.1+ adds `maxRetries = 3`: after 4 network-error failures (e.g. Wi-Fi without internet) it deletes the whole queue, so not 3.38.2. 3.39.0+ needs Kotlin 2.1 / AGP 8.9. Verified end to end on the emulator (offline previous session, broken DNS, logout/login; 58 events, no duplicates) |
| 2026-12-20 | **Logout keeps the common properties** (user, option B). `TelemetrySender.reset()` registers the remembered super properties again right after the provider's reset. New `setSuperProperties(..., clearOnReset: true)`: the campaign (`project.dart`) is dropped at logout and set again when the next user picks a project. Golden file regenerated: +1 `register` after `reset` (+2 APP taps pending since 2026-12-16) |
---

## 6. Open questions

- ⏸️ **Deferred by the user (2026-12-01), Enumeration audit:**
  1. QR scanner (`OPEN_SCANNER`) opens a plain `MaterialPageRoute` named `/qr-scanner` (`open_scanner_executor.dart:85`), which the resolver ignores (`app_screen_resolver.dart:34`). No scanner screen view; scan time counts towards `searchBeneficiary`. Fix idea: name non-auto_route `PageRoute`s that have a route name.
  2. Household Overview header Back is a NAVIGATION push to `searchBeneficiary`, not a pop: recorded `forward` (phone back gives `back`) and the stack gains a duplicate Search. App behaviour bug, not telemetry.
  3. `CurrentBoundaryRoute` (select village) is `APP` on entry but `HOUSEHOLDSTRATEGY` on exit (Back from Search, `BACK_NAVIGATION` HOME, lands on it before Home); no `navigated` from it to `searchBeneficiary` (module starts fresh). Revisit with Flow start/finish (type 6). **2026-12-04:** the missing `navigated` is solved by gap 10 (sent as `APP`, once gap 12 is on); the exit part is still open.

- 🔍 Is `FIREBASE_CONFIG.enableAnalytics` true on dev? If false, nothing is sent (check on the device test) — superseded 2026-12-09: the switch is now `APP_CONFIG.ENABLE_TELEMETRY`, not set on any tenant yet
- 🔍 Do pre-login anonymous screens join the user after `identify`? (test on our PostHog server)
- 🔍 Does the server FormConfig schema accept the extra `analytics` key, and does the admin console keep unknown keys on save?
- ✅ ~~No campaign/project property is sent yet (charts split by tenant, not campaign)~~ — 2026-12-10: `campaign_number` + `campaign_type` on every event (see decisions)
- ✅ ~~Does PostHog `reset()` at logout clear the registered common properties (`tenant_id`, `app_env`, `app_version`, `device_id`, `connectivity`) until app restart?~~ **Yes** (seen on PostHog 2026-12-18, on both 3.14.1 and 3.38.0). Fixed 2026-12-20, see decisions log

---

## 7. Gotchas

- `flutter pub get` rewrites the `digit_ui_components` lock entry to git (local overrides) — restore it to hosted.
- `ios/Runner/Info.plist` has CRLF line endings — edit in binary mode.
- A wrong device/emulator clock gives wrong event dates in PostHog.
- `digit_flow_builder` and `digit_forms_engine` are published shared packages — any change needs a version bump + CHANGELOG.
- PostHog self-hosted = free-plan features only.
- Flow builder swallows action errors and still runs the next action; config `onError` is ignored except in `OPEN_SCANNER`. A failed save still shows the success screen (product bug, not fixed; raise separately).
