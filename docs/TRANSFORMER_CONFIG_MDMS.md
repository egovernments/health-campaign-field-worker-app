# Move the transformer config to MDMS

**Date:** 2026-12-29
**Status:** The schema and all 39 records are in QA MDMS. The app code reads them. Key order issue fixed (section 4). The fix is not tested on a device yet

## 1. Summary

The transformer config says how a submitted form becomes a saved record. For example, `"memberCount": "householdDetails.memberCount"` means "take `memberCount` from the `householdDetails` page and put it in the household record".

Today it is hardcoded in `packages/digit_flow_builder/lib/data/transformer_config.dart`, so every mapping fix needs a new APK. We will move it to MDMS, the server's config store.

**Decisions**

- Each config is its own MDMS record: 39 today, such as `delivery` and `stock`. They are shared by all campaigns in the tenant. This replaces the earlier plan of one combined record.
- The app fetches all the records in one API call and combines them into one map.
- The records have their own master. They do not go inside `FormConfig` or `HCM.APP_CONFIG`.
- They replace the Dart file. There is no hardcoded fallback in the APK.

## 2. Current and new flow

| Step | Today | After the change |
|---|---|---|
| Source | Dart map `jsonConfig`, compiled into the APK | 39 MDMS records |
| Download | None | At project selection, right after `FormConfig`. One API call |
| Saved on the phone | Not needed | SharedPreferences key `app_transformer_config` |
| Form submit (`FETCH_TRANSFORMER_CONFIG`) | Reads `jsonConfig[configName]` | Reads the downloaded map |
| Edit prefill (`REVERSE_TRANSFORM`) | Reads `jsonConfig[configName]` | Reads the downloaded map |

Despite its name, `FETCH_TRANSFORMER_CONFIG` does not call the server, today or after this change.

In app code, only the two transformer executors read the Dart map. Its 39 entries (about 71 KB as JSON) are plain data with no Dart logic, so they convert directly to JSON.

## 3. MDMS records

- **Schema code:** `HCM-ADMIN-CONSOLE.TransformerConfig`
- **Unique field:** `name`, which is the config name the app looks up
- **Records:** one per config, 39 per tenant

```json
{
  "name": "complaintRegistration",
  "fallbackModel": "PgrServiceModel",
  "models": {
    "PgrServiceModel": {
      "mappings": { "tenantId": "__context:tenantId" }
    }
  }
}
```

The example is shortened. `name`, `fallbackModel` and `models` are required, and `multiEntityField` is optional. The schema rejects any other top-level field.

**Checked on QA (2026-12-29):** tenant `qa` has 39 active records. Their content matches `transformer_config.json` with 0 differences.

### How the app fetches them

One search returns all the records:

```
POST /egov-mdms-service/v2/_search

"MdmsCriteria": {
  "tenantId": "qa",
  "schemaCode": "HCM-ADMIN-CONSOLE.TransformerConfig",
  "limit": 5000
}
```

- **No `name` filter:** the app needs every record.
- **`limit` is needed:** without it, MDMS returns only 10 records. The app's `searchMDMS` already sends 5000 by default.
- **Combining:** the app uses each record's `name` as the key, which gives the same map as the old Dart file.

### Why not `HCM.APP_CONFIG`?

`HCM.APP_CONFIG` holds app-wide settings such as sync mode, search radius and the telemetry switch. The app downloads it only when the phone has no saved copy, and no code was found that refreshes it. Installed apps would not receive mapping updates.

## 4. App behaviour

| Situation | Behaviour |
|---|---|
| Project selected | Download all records in one call, check them, combine them, save the result and use it |
| Download fails, no records are found, or any record is invalid | Show the existing `appConfig` sync error with Retry. Do not overwrite a saved copy |
| App restarted offline | Use the saved copy |
| App updated on a phone whose project is already set up | Fetch the records at startup, because the project download is skipped in this case. If that fails, show the same error with Retry |

The app must not continue without mappings, because submitted forms would not be saved correctly.

Form submits and offline work make no API calls for the config.

### Key order

MDMS does not keep the order of the keys in a record. It returns them shortest first, then alphabetically.

- **Issue:** the mapper created a record's ID only when it reached `clientReferenceId`. In MDMS order, a `__ref:` to that ID often came first and failed with `Reference not found`. No record was created for 15 of the 39 configs, including registration, delivery and complaints.
- **Fix (2026-12-30):** `FormEntityMapper` creates the IDs of all records before it maps any field. It then creates the ID of each nested object or list item before mapping that block's fields, at any depth. The MDMS records did not change.

**Rules for a `__ref:Name.clientReferenceId` in new configs**

- The order of keys and models does not matter.
- The target's `clientReferenceId` must be exactly `__generate:uuid`.
- It can point to its own block, any block around it, or the main ID of any record in the same config.
- The ID of a nested object or list item can't be used outside that block. The save fails with `Reference not found`.

## 5. File changes

`<app>` is `apps/health_campaign_field_worker_app` and `<builder>` is `packages/digit_flow_builder`.

### New

| File | Purpose |
|---|---|
| `<builder>/lib/data/transformer_config_registry.dart` | Holds the downloaded map in memory and looks up an entry by name |
| `<app>/lib/utils/transformer_config_store.dart` | Downloads, checks, saves and loads the config. |
| `<app>/lib/sampleJsonConfigs/mdms_jsons_files/transformer_config.json` | All 39 configs in one file, used by tests and to compare with MDMS. Not bundled in the APK |
| Tests for the registry and the store | See section 8 |
| `<app>/test/utils/transformer_key_order_test.dart` | Checks that every config works in any key order |

### Modified

| File | Change |
|---|---|
| `<builder>/lib/action_handler/executors/transformer_executor.dart` | Read from the registry |
| `<builder>/lib/action_handler/executors/reverse_transformer_executor.dart` | Read from the registry |
| `<builder>/lib/flow_builder.dart` | Export the registry |
| `packages/digit_data_converter/lib/src/transformer_service.dart` | Create the IDs of each block before mapping it, so key order does not matter |
| `<app>/lib/models/entities/mdms_master_enums.dart` | Add the `TransformerConfig` master |
| `<app>/lib/models/entities/mdms_master_enums.mapper.dart` | Regenerated |
| `<app>/lib/blocs/project/project.dart` | Download at project selection, and at startup when no copy is saved |
| `<app>/lib/main.dart` | Load the saved copy at startup |
| `<app>/test/utils/vaccinated_elsewhere_test.dart` | Load the mappings from the JSON file |
| `<app>/test/unique_id_flow/m1_transformer_wipes_widget_data_test.dart` | Load the mappings from the JSON file |

### Deleted

| File | Reason |
|---|---|
| `<builder>/lib/data/transformer_config.dart` | Its content moves to the JSON file. JSON has no comments, so its explanatory comments remain only in git history |

### Design decision: keep the store and the registry separate

**Decision (2026-12-29):** the transformer config store stays in the app, and `TransformerConfigRegistry` stays in the flow builder package. They will not be merged.

| | Store | Registry |
|---|---|---|
| **File** | `<app>/lib/utils/transformer_config_store.dart` | `<builder>/lib/data/transformer_config_registry.dart` |
| **Job** | Downloads and checks the config, saves it on the phone and loads it at startup | Holds the mappings in memory |
| **Used by** | App code: `project.dart` and `main.dart` | The two transformer executors in the package |

**Reasons**

- The app depends on the package, not the other way round. The executors are in the package, so they cannot import the store from the app.
- The app passes the mappings to the package with `TransformerConfigRegistry.setConfig(...)`. The registry is empty each time the app starts, so the store fills it again from the saved copy.
- Forms already work this way: the app downloads `FormConfig` and passes the screens to the package with `FlowRegistry.setConfig(...)`.

**Alternative rejected:** one class inside the package. The package would then need to know about the app's MDMS setup and phone storage.

## 6. Order of work

1. Done: generate the JSON from the Dart map by script, and confirm there are 0 differences.
2. Done: make the app changes and delete the Dart file.
3. Done: create the schema and the 39 records in MDMS on QA.
4. Done: change `transformer_config_store.dart` and its tests to read the 39 records.
5. Done: make the mapper independent of key order.
6. **Next:** test on a device against QA.
7. Create the schema and the 39 records for every tenant on every other environment.
8. Release the APK.

**Step 7 must finish before step 8.** Without any records, users of the new APK cannot get past project selection.

## 7. Risks

| Risk | What to do |
|---|---|
| Every flow that saves through a form depends on this: registration, delivery, stock, complaints, referral, polio and AEFI | Test each flow before release |
| One bad edit affects every campaign in the tenant that uses that config | Have every change to a record reviewed |
| If one record is deleted or deactivated, the download still succeeds, and only forms using that config fail | After every change, check that the tenant has all the expected records |
| An edit may not match older forms or app versions still on phones | Keep edits backward compatible |
| Phones get a new version at project selection, not immediately | Allow for this delay when publishing a fix |

A new APK is still needed for a new `__` instruction (such as `__context:` or `__generate:`) or a new database column.

## 8. Testing

**Automated**

- The JSON matches the Dart map for all 39 entries, checked before the Dart file is deleted.
- An entry is found by name, and an unknown name returns nothing.
- Several records are combined into one map, keyed by `name`.
- An invalid record is rejected.
- A failed download does not overwrite the saved copy.
- The saved copy loads at startup.
- All 39 configs save the same records in the original, MDMS and reversed key order, and prefill the same form in MDMS order.
- Made-up nested configs, up to 4 levels deep, use the right ID in any key order.
- An ID of a nested block can't be used outside it.
- `flutter analyze` on the changed files, and the existing tests.

**On a device**

1. Submit a record, then edit it.
2. Change a visible mapping in MDMS, select the project again, and submit on the same APK.
3. Restart in airplane mode and submit.
4. Update from the old APK with a project already set up, then submit.

## 9. Open points

- Check whether a transformer master already exists on UAT.
- Decide who reviews and publishes changes to the records.
- `polio_outside_vaccination.dart:3137` uses the config name `clfSession`, which is not in the current map. This problem exists today and is not part of this change.
