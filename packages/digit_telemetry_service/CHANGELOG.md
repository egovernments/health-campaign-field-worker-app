## Unreleased

* **Fix:** common properties (e.g. `tenant_id`, `app_version`, `device_id`, `connectivity`) are kept on events after logout. `reset()` sets them again right after the tool's reset, which (in PostHog) dropped them until the app restarted. New `setSuperProperties(..., clearOnReset: true)` for properties of the user's session (e.g. the campaign), which are dropped at logout instead

* **Breaking (config):** `track` values are upper case, like other enum values in flow configs: `SCREENS`, `NAVIGATION`, `BACK_NAVIGATION`, `TIME_ON_SCREEN` (APP rules only: `CONNECTIVITY`). Lower-case values are no longer read
* **Breaking (config):** taps no longer need `actions` in `track` (`TrackCapability.actions` removed). A tap is sent when the widget's own config has `"analytics": { "track": true }` and the module's `analytics` block is enabled; a module with no block or `"enabled": false` sends nothing, taps included. APP taps (`actionTapped` from app code) are sent whenever the APP rules track the screen
* `TrackingPolicy.forModule` ignores a `screens` filter: screens, steps and time on screen are on or off for the whole module. A screen filter is still read by `TrackingPolicy.fromJson` (APP rules). New `TrackingPolicy.tracksScreen`

* `TelemetryEvents.offline` / `online` (with `network_type`, `offline_seconds`) and `TrackCapability.connectivity` (`"CONNECTIVITY"`), for the app's connectivity events under its APP rules; `TelemetryEvents.connectivity` (`connectionOnline` / `connectionOffline`) for the common property on every event

* `TelemetryEvents.dataShareCompleted` (`data_share_completed`) with `direction` `send` / `receive`, for the app's peer-to-peer data share success

* `TelemetryEvents.campaignNumber` (`campaign_number`) and `campaignType` (`campaign_type`): keys for the selected campaign, sent by the app on every event

* `ScreenTracker`: the step from an APP screen (e.g. home or boundary selection) into a module's first screen is sent as `navigated` with module `APP`, as `appPolicy` allows (it was not sent: opening a module cleared the current screen). Not sent when switching from another module, or when home is back before any module screen

## 0.0.1

* One front door: `DigitTelemetry` (`DigitTelemetry.instance`) is the only API app code calls: setup, user, `moduleOpened`, `routeObserver`, `actionTapped`, `track`. Internals (`TelemetrySender`, `ScreenTracker`, `TelemetryRouteObserver`) are not exported
* `TelemetryProvider` interface and a PostHog provider (`PosthogProvider`); `TelemetrySender` remembers identity and common properties until started, drops personal-looking keys and never throws
* `TrackingPolicy` to decide which modules, screens and capabilities are tracked; `TrackingPolicy.forModule` reads a module's `analytics` block from its flow config, and `screenContext` names the navigation params sent with each screen view
* `ScreenTracker`: screen views, forward and back steps, time on screen (paused in background); each module has its own policy; screens outside any module are sent as module `APP` under `appPolicy`; home sends a screen view and ends the module; a flow screen with no module open is not sent
* Taps: `actionTapped` sends `action` (`widget`, `widget_type`, `action_types`, the screen's `screenContext` and fixed properties) for the current screen; the module's `track` list needs `actions` (master switch)
* `TelemetryEvents`: catalog of every event name and property key
