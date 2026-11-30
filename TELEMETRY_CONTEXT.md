# Telemetry context (PostHog) — HCM field worker app

Shared context for the telemetry work. Read this first before coding, and update it after every decision.

- **Last updated:** 2026-11-30 (Screen viewed coded)
- **Discussion page (visual version):** https://claude.ai/artifact/CmRkwA4HTzz7sS533o1erh (private to the owner until shared)
- **Requirements:** `UX Metrics - HCM` sheet → **APK Metrics** tab (83 metrics, grouped by the Approach column)
- **Status legend:** ✅ Built · 🟢 Approved (design agreed, not coded) · 🟡 Open (needs a decision) · ⏸️ Deferred (decide at implementation) · 🔍 To check

> "Approved" means the design is agreed. Code is written only after a separate implementation plan is approved.
>
> **Decisions are not hard rules** (user, 2026-11-30). During implementation we use what works best and may change any decision here. When one changes, update it in place, note why in the decisions log, and tell the user.

---

## 1. Current state of the code

- **Branch:** `posthog`
- **Committed:** `3d2a7de70 feat(telemetry): add digit_telemetry_service package`
- **Uncommitted** (as of 2026-11-30, after Screen viewed was coded):

| Git state | Files |
|---|---|
| Staged | `android/app/src/main/AndroidManifest.xml`, `android/build.gradle`, `ios/Runner/Info.plist`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `pubspec.yaml`, `pubspec.lock` |
| Modified (app) | `lib/app.dart`, `lib/blocs/app_initialization/app_initialization.dart`, `lib/blocs/auth/auth.dart`, `lib/main.dart`, `lib/pages/home.dart`, `lib/utils/environment_config.dart`, `lib/utils/flow_navigation_utils.dart`, `lib/sampleJsonConfigs/polio_household_strategy.dart`, `lib/sampleJsonConfigs/mdms_jsons_files/polio_household_strategy.json` |
| Modified (package) | `packages/digit_telemetry_service/`: `lib/src/navigation_tracker.dart`, `lib/src/tracking_policy.dart`, `lib/digit_telemetry_service.dart`, `test/navigation_tracker_test.dart`, `README.md`, `CHANGELOG.md` |
| Untracked | `lib/telemetry/` (app_screen_resolver, app_screen_policy, telemetry_modules, telemetry_switch) |

(App paths are under `apps/health_campaign_field_worker_app/`.) `aefi_telemetry.json` was deleted by the user (2026-11-30).

**TEMP code to revert before PR**
- `home.dart` `_kForceSamplePolioEnumeration` (+ the commented-out `if (schemaJsonRaw != null)` line in the Registration tile): Polio Enumeration always opens from the bundled sample, because the server FormConfig has no `analytics` block yet.

**Verified so far:** AEFI screen views and `navigated` steps reached PostHog (dev server, project 1) with the old TEMP policy. Screen viewed rework: package tests pass (16), `flutter analyze` 0 errors; **not yet checked on a device**.

---

## 2. Architecture in brief

| Piece | File | Job |
|---|---|---|
| Public API | `packages/digit_telemetry_service/lib/src/digit_telemetry.dart` | `DigitTelemetry.instance`: `screen`, `track`, `identify`, `reset`, super properties. Drops personal-looking keys and non text/number/bool values (`clean()`). Never throws |
| Provider | `.../src/providers/posthog_provider.dart` | Only file that imports PostHog. Swap the tool by writing another provider |
| Rules | `.../src/tracking_policy.dart` | `TrackingPolicy.fromJson` reads `enabled`, `modules`, `track`, `screens.include/exclude` (with `*`), `screenContext`; `forModule(module, analyticsBlock)` reads one module's block (no block = off) |
| Tracker | `.../src/navigation_tracker.dart` | `TelemetryRouteObserver` + `NavigationTracker`: sends `$screen` and `navigated` (from, to, direction, seconds_on_screen); one step per frame; pauses in background. Per-module policy from `moduleOpened(module, policy:)`; screens outside a module = `APP` under `appPolicy`; Home sends `$screen` and ends the module; flow screen with no module → dropped + debug warning |
| Screen namer | `apps/.../lib/telemetry/app_screen_resolver.dart` | Names routes from flow config: page name, `<form>/<page>` (honours `startPage`), `<form>/summary`, else route name; Home → `TelemetryRoute.home`; popups and the 4 wrapper routes ignored; flow/form routes marked `isFlowScreen` with their `navigationParams` |
| APP rules | `apps/.../lib/telemetry/app_screen_policy.dart` | `appScreenPolicy`: screens only, include `*`, empty exclude list |
| Kill switch | `apps/.../lib/telemetry/telemetry_switch.dart` + `app_initialization.dart` `onChange` | On every `AppInitialized`: `enableAnalytics == true` → `start()` (+ `app_started` once), else `stop()`. Off until the config loads. `.env` host/key still required (`start()` skips an unconfigured provider) |
| Setup | `apps/.../lib/main.dart` | Initialize provider, `appPolicy`, super properties `tenant_id`, `app_env`, `app_version`, `recordAppStart` |
| User | `apps/.../lib/blocs/auth/auth.dart:64` | `identify(user UUID, roles)` on login, `reset()` on logout |
| Module start | `apps/.../lib/telemetry/telemetry_modules.dart` | `startTelemetryModule(moduleKey, moduleData)` reads `moduleData['analytics']`; called in `flow_navigation_utils.dart` (both branches) and `home.dart` (Registration tile ×2, Attendance) |
| Observer | `apps/.../lib/app.dart` root delegate | `TelemetryRouteObserver(resolveTelemetryRoute)` next to `AppRouterObserver`; nested routers inherit it |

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
| Turned on by | Module `analytics` block, `"screens"` in `track` | App rule in code (`appPolicy`) + MDMS kill switch |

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

**Static screens: why nothing is sent today**
1. Observer is only on the logged-in router (`authenticated.dart:1254`); language + login are on the logged-out router (`app_router.dart:67–78`), whose only observer is the logging `AppRouterObserver` (`app.dart:558`).
2. Tracker drops screens when no module is open (`navigation_tracker.dart:187`).
3. Home sends no screen view (`navigation_tracker.dart:171–180`).

**Wrapper routes are skipped** (`UnauthenticatedRouteWrapper`, `AuthenticatedRouteWrapper`, `SurveyFormWrapperRoute`, `PeerToPeerWrapperRoute`): they only hold a nested router; the screens inside them are tracked because nested `AutoRouter`s inherit root observers (`inheritNavigatorObservers: true`, auto_route 9.3.0; no router in the app turns it off). Each router must get its own observer instance (`() => [ ... ]`), never one shared object.

**Entries that skip `navigateToFlowModule`** (they keep their own setup)

| Entry | Module | Why separate |
|---|---|---|
| `home.dart:2458` | `REGISTRATION` / `HOUSEHOLDSTRATEGY` (by `isPolio`) | Reads downloaded schema itself; always sets delivery-method scope |
| `home.dart:2471` | same, sample fallback | No schema downloaded |
| `home.dart:3053` | `ATTENDANCE` | Flows built into the app (`attendance_flows.dart`), not from the server |

Fix: call `startTelemetryModule(moduleKey, moduleData)` before each push. Attendance's `analytics` block goes in `attendance_flows.dart`.

**Example events**
```json
{ "event": "$screen", "properties": { "$screen_name": "HOUSEHOLD/householdLocation",
  "module": "REGISTRATION", "screen": "HOUSEHOLD/householdLocation", "purpose": "edit_household",
  "tenant_id": "<tenant>", "app_env": "<env>", "app_version": "<x.y.z>" } }

{ "event": "$screen", "properties": { "$screen_name": "LoginRoute", "module": "APP", "screen": "LoginRoute" } }
```

**Dashboard:** Trends on `$screen` (breakdown `module` / `$screen_name` / `purpose`), User Paths for next screens. Row 2 Page Views, rows 3–10 success markers. Time on screen comes from `navigated.seconds_on_screen`, not `$screen`.

### 3.2 Button tap — 🟡 in review

One event, `action`, per tracked tap. Sheet rows 15 (Engagement Rate) and 16–42. Nothing built yet.

**Three kinds of buttons**

| Kind | Examples (rows) | How a tap is caught |
|---|---|---|
| A. Config buttons (flow builder) | Register Beneficiary 16, Scan Voucher 17, Open 19, Add Member 23, Deliver Intervention 26, Refer 33, File Complaint 34, stock cards 35–40, Insufficient-stock OK popup 32 | One callback `FlowBuilderEvents.onWidgetTap(widgetJson)` at the start of each widget's tap |
| B. Form page buttons (forms engine Next/Submit from `actionLabel`, `forms_render.dart:285`, `1213`) | Save Location 20, Save Household Details 21, Save Beneficiary 22 | 🟢 **B1 (decided 2026-11-30):** count the outcomes (see below) |
| C. Static Dart buttons | Sync, language, Share/Receive, village | One line of code per button; mostly App events (type 7) |

**Decided**
- **Off unless switched on:** a config button is tracked only with `"analytics": { "track": true }` on the widget. No block or `"track": false` = not tracked. Every button the sheet needs gets the block in every campaign config that has it; new buttons are not tracked until the block is added.
- **Widgets that count:** buttons, cards, menu cards, panel-card actions, icon buttons, scanner results. Not input changes (date, toggle, select, signature).
- **Taps carry the screen's task detail:** the same `screenContext` keys as `$screen` (`purpose`, `stockEntryType`).

**How one tap is decided:** module block has `"actions"` in `track` → widget `analytics.track == true` → id = `analytics.id` → `fieldName` → `label` → `heading` (labels are localization keys, same in every language) → add `screenContext` keys + fixed `analytics.properties` → send `action`.

```json
{ "fieldName": "registerBeneficiary", "analytics": { "track": true } }
{ "fieldName": "clearFilter2",
  "analytics": { "track": true, "id": "register_skip_low_ids", "properties": { "id_pool": "low" } } }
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

**🟢 Form page buttons (kind B): B1 chosen (2026-11-30)**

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
  "properties": { "analytics": { "track": true, "id": "household_created" } } }
```
- No block or `"track": false` = not recorded (same rule as buttons). Optional `id` → sent as `save_id`.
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
- [x] ☑️ #6 Helper `startTelemetryModule(moduleKey, moduleData)` — new `lib/telemetry/telemetry_modules.dart`; used in `flow_navigation_utils.dart:73`
- [x] ☑️ #7 Call it before the pushes at `home.dart:2458`, `2471`, `3053`
- [x] ☑️ #8 Remove TEMP AEFI-only policy (`main.dart:123–133`)
- [x] ☑️ #9 Name a form opened at a later page by the page actually shown (`startPage`, e.g. `hf_referral.dart:124`) (`app_screen_resolver.dart`)

**Which job a screen is doing**
- [x] ☑️ #10 `screenContext` in `tracking_policy.dart`; resolver passes route `navigationParams`; tracker copies listed keys onto `$screen`

**Config**
- [x] ☑️ #11 `analytics` block — **Enumeration only** (`polio_household_strategy.dart` + `.json`, `screenContext: ["purpose"]`). Other modules later, config only (REGISTRATION/SMC/bednet `purpose`, INVENTORY `stockEntryType`, Attendance in `attendance_flows.dart`). Server FormConfig: follow-up
- [x] ☑️ #12 `purpose` on the 4 HOUSEHOLD navigations of Enumeration (`.dart` + `.json`): `edit_household`, `reopen_closed_household`, `register_household` ×2 (Register button, "Skip & continue" in the low-ID popup). Other registration configs later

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
| 2026-11-30 | Package API: single `NavigationTracker.policy` replaced by `appPolicy` + per-module `moduleOpened(module, policy:)`; `TelemetryRoute.home(key)`; `TelemetryRoute.screen(key, isFlowScreen:, params:)` |

---

## 6. Open questions

- 🔍 Is `FIREBASE_CONFIG.enableAnalytics` true on dev? If false, nothing is sent (check on the device test)
- 🔍 Do pre-login anonymous screens join the user after `identify`? (test on our PostHog server)
- 🔍 Does the server FormConfig schema accept the extra `analytics` key, and does the admin console keep unknown keys on save?
- 🟡 No campaign/project property is sent yet (charts split by tenant, not campaign)
- 🟡 Button tap: keep `"actions"` in the module block as a master switch? (suggestion: keep)

---

## 7. Gotchas

- `flutter pub get` rewrites the `digit_ui_components` lock entry to git (local overrides) — restore it to hosted.
- `ios/Runner/Info.plist` has CRLF line endings — edit in binary mode.
- A wrong device/emulator clock gives wrong event dates in PostHog.
- `digit_flow_builder` and `digit_forms_engine` are published shared packages — any change needs a version bump + CHANGELOG.
- PostHog self-hosted = free-plan features only.
- Flow builder swallows action errors and still runs the next action; config `onError` is ignored except in `OPEN_SCANNER`. A failed save still shows the success screen (product bug, not fixed; raise separately).
