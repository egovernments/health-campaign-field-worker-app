# digit_telemetry_service

Product telemetry for DIGIT apps behind one provider-independent API.

App code calls one class, `DigitTelemetry`, through `DigitTelemetry.instance`,
from anywhere (no `BuildContext` needed), and never imports a telemetry SDK.
Each telemetry tool is a `TelemetryProvider`; the package ships
`PosthogProvider`. Changing the tool means writing one provider class and
changing the line that passes it to `DigitTelemetry.initialize`.

## Architecture

```
app code (screens, blocs, buttons, router, flow-builder hook)
        │   DigitTelemetry.instance.<call>()   ← the only API
        ▼
DigitTelemetry ─────────────┬──────────────────────────┐
  (front door, no logic)    │ screen-bound             │ user, app events
                            ▼                          ▼
                     ScreenTracker ──────────▶ TelemetrySender ──▶ TelemetryProvider
                       │ reads                  (sends, privacy,     (PosthogProvider)
                       ▼                         on/off)                    │
             TrackingPolicy + TelemetryEvents                               ▼
                                                                          PostHog
TelemetryRouteObserver: route changes ──▶ ScreenTracker
```

| Class | Exported | Does | Does not |
|---|---|---|---|
| `DigitTelemetry` | yes | The only API: setup (`initialize`, `start`, `stop`, `isEnabled`, `setSuperProperties`, `appPolicy`), user (`identify`, `reset`), where the user is (`moduleOpened`, `routeObserver`), events (`actionTapped`, `track`). Never throws. | Hold logic or state; it hands each call to the class below. |
| `ScreenTracker` | no | Knows the open module and its policy, the screen on top and its params, time on screen (paused in background); one step per frame; sends `$screen`, `navigated`, `action` after the policy check. | Talk to the tool, filter personal data, know about login. |
| `TelemetrySender` | no | Sends: on/off, remembers the user and common properties until `start` (and sets the common ones again after `reset`), drops personal-looking keys and unsupported values, catches every provider error. | Know about screens, modules or rules. |
| `TelemetryRouteObserver` | no (`TelemetryRoute`, `TelemetryRouteResolver` are) | Turns push / pop / replace into "screen shown" / "home shown". | Name screens (the app's resolver does). |
| `TrackingPolicy` | yes | What may be sent: modules, screens (with `*`), capabilities (`SCREENS`, `NAVIGATION`, `BACK_NAVIGATION`, `TIME_ON_SCREEN`; APP only: `CONNECTIVITY`), `screenContext`. Built from JSON; `forModule` reads one module's `analytics` block (whole module on or off, no screen filter); `fromJson` builds the APP rules (with a screen filter). | Send anything. |
| `TelemetryEvents` | yes | Every event name and property key (`navigated`, `action`, `app_started`, `module`, `screen`, …). | Contain behaviour. |
| `TelemetryProvider`, `PosthogProvider` | yes | Translate calls to one tool's SDK. `posthog_provider.dart` is the only file that imports `posthog_flutter`. | Anything else. |

## Use

```dart
// Once, at app start.
DigitTelemetry.initialize(PosthogProvider(host: host, apiKey: apiKey));
await DigitTelemetry.instance.setSuperProperties({'tenant_id': tenant});
DigitTelemetry.instance.appPolicy = TrackingPolicy.fromJson({
  'enabled': true,
  'modules': [TelemetryEvents.appModule],
  'track': ['SCREENS'],
  'screens': {'include': ['*'], 'exclude': []},
});
await DigitTelemetry.instance.start(); // e.g. when a config switch is on

// Router: one observer per navigator (nested routers inherit it).
navigatorObservers: () => [
  DigitTelemetry.instance.routeObserver((route) => /* TelemetryRoute.screen(
      '...'), TelemetryRoute.home('HomeRoute') or null */),
],

// When a module opens: its flow config's `analytics` block decides.
DigitTelemetry.instance.moduleOpened('AEFI', moduleData);

// Login / logout. Super properties stay on events after logout, except
// those of the user's session, set with clearOnReset.
DigitTelemetry.instance.identify(userUuid, properties: {'roles': roles});
await DigitTelemetry.instance.setSuperProperties(
    {'campaign_number': number}, clearOnReset: true);
DigitTelemetry.instance.reset();

// A tap in code, and an app-level event.
DigitTelemetry.instance.actionTapped('syncButton', widgetType: 'button');
DigitTelemetry.instance.track(TelemetryEvents.appStarted,
    properties: {TelemetryEvents.seconds: 3});
```

A module's `analytics` block (no block or `"enabled": false` = nothing is
sent for the module, button taps included):

```json
"analytics": {
  "enabled": true,
  "track": ["SCREENS", "NAVIGATION", "BACK_NAVIGATION", "TIME_ON_SCREEN"],
  "screenContext": ["purpose"]
}
```

- `track` values are upper case and switch on screens, steps and time on
  screen for the whole module. There is no per-flow or per-screen filter.
- Button taps are not in `track`: a widget is tracked when its own config has
  `"analytics": { "track": true }` and the module is enabled.

## Adding a new event

1. Add its name and property keys to `TelemetryEvents`.
2. Add one method to `DigitTelemetry`.
3. If it needs the module or screen, implement it in `ScreenTracker`;
   otherwise send it through `TelemetrySender`.
4. Connect the app side (or a flow-builder / forms-engine hook) in the app's
   telemetry setup.
5. Add tests. `test/golden_journey_test.dart` freezes what reaches the
   provider for a scripted session; extend its script and regenerate the
   golden file only on purpose.

## PostHog: settings the host app must add

A pure Dart package cannot change the app's native settings.

- **Android** `AndroidManifest.xml`, inside `<application>`:
  ```xml
  <meta-data android:name="com.posthog.posthog.AUTO_INIT" android:value="false" />
  ```
- **iOS** `Info.plist`: key `com.posthog.posthog.AUTO_INIT`, value `false`.
- **Kotlin 1.8 apps**: `posthog_flutter` 5.0.0 pulls `posthog-android:3.+`.
  Pin it to `3.14.1` in `android/build.gradle` with a `resolutionStrategy`.

## Adding another provider

1. Add `lib/src/providers/<tool>_provider.dart` implementing `TelemetryProvider`.
2. Export it from `lib/digit_telemetry_service.dart` and add the SDK to
   `pubspec.yaml`.
3. In the app, pass the new provider to `DigitTelemetry.initialize`.
