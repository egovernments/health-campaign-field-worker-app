## Unreleased

* `TelemetryEvents.offline` / `online` (with `network_type`, `offline_seconds`) and `TrackCapability.connectivity` (`"connectivity"`), for the app's connectivity events under its APP rules; `TelemetryEvents.connectivity` (`connectionOnline` / `connectionOffline`) for the common property on every event

* `TelemetryEvents.campaignNumber` (`campaign_number`) and `campaignType` (`campaign_type`): keys for the selected campaign, sent by the app on every event

* `ScreenTracker`: the step from an APP screen (e.g. home or boundary selection) into a module's first screen is sent as `navigated` with module `APP`, as `appPolicy` allows (it was not sent: opening a module cleared the current screen). Not sent when switching from another module, or when home is back before any module screen

## 0.0.1

* One front door: `DigitTelemetry` (`DigitTelemetry.instance`) is the only API app code calls: setup, user, `moduleOpened`, `routeObserver`, `actionTapped`, `track`. Internals (`TelemetrySender`, `ScreenTracker`, `TelemetryRouteObserver`) are not exported
* `TelemetryProvider` interface and a PostHog provider (`PosthogProvider`); `TelemetrySender` remembers identity and common properties until started, drops personal-looking keys and never throws
* `TrackingPolicy` to decide which modules, screens and capabilities are tracked; `TrackingPolicy.forModule` reads a module's `analytics` block from its flow config, and `screenContext` names the navigation params sent with each screen view
* `ScreenTracker`: screen views, forward and back steps, time on screen (paused in background); each module has its own policy; screens outside any module are sent as module `APP` under `appPolicy`; home sends a screen view and ends the module; a flow screen with no module open is not sent
* Taps: `actionTapped` sends `action` (`widget`, `widget_type`, `action_types`, the screen's `screenContext` and fixed properties) for the current screen; the module's `track` list needs `actions` (master switch)
* `TelemetryEvents`: catalog of every event name and property key
