/// Every event name and property key the telemetry code sends, in one place.
///
/// Dashboards filter on these exact strings, so changing a value here changes
/// what reaches PostHog. Add a new event's names here before using them.
///
/// Does: name events and properties.
/// Does not: contain behaviour.
abstract final class TelemetryEvents {
  // ---- Event names ---------------------------------------------------------

  /// A screen came to the top. Sent through the provider's screen call, which
  /// PostHog stores as `$screen` with `$screen_name`.
  static const screenViewed = r'$screen';

  /// A step from one screen to another.
  static const navigated = 'navigated';

  /// A tap on a widget whose tracking is switched on.
  static const action = 'action';

  /// The app is ready, sent once per launch.
  static const appStarted = 'app_started';

  /// The device lost Wi-Fi and mobile data; sent at the drop.
  static const offline = 'offline';

  /// The connection is back after an [offline].
  static const online = 'online';

  /// A peer-to-peer data share finished on this device, with [direction]
  /// [send] or [receive].
  static const dataShareCompleted = 'data_share_completed';

  // ---- Property keys -------------------------------------------------------

  /// Module the event belongs to, e.g. `HOUSEHOLDSTRATEGY`, or [appModule].
  static const module = 'module';

  /// Screen key, e.g. `HOUSEHOLD/beneficiaryLocation`.
  static const screen = 'screen';

  /// `navigated`: the screen that was left.
  static const from = 'from';

  /// `navigated`: the screen that came to the top, or [home].
  static const to = 'to';

  /// `navigated`: [forward] or [back]. `data_share_completed`: [send] or
  /// [receive].
  static const direction = 'direction';

  /// `navigated`: seconds spent on `from`, paused while in the background.
  static const secondsOnScreen = 'seconds_on_screen';

  /// `action`: the widget's name (`fieldName`, else `label`, ...).
  static const widget = 'widget';

  /// `action`: the widget's kind, e.g. `button`.
  static const widgetType = 'widget_type';

  /// `action`: the action types the tap runs, joined with commas.
  static const actionTypes = 'action_types';

  /// `app_started`: seconds from launch until the app was ready.
  static const seconds = 'seconds';

  /// `online`: [wifi] or [mobile].
  static const networkType = 'network_type';

  /// `online`: seconds from the drop until the connection came back.
  static const offlineSeconds = 'offline_seconds';

  /// On every event: [connectionOnline] or [connectionOffline] at the
  /// moment the event was recorded.
  static const connectivity = 'connectivity';

  /// On every event after a campaign (project) is selected: its number
  /// (the project's `referenceID`).
  static const campaignNumber = 'campaign_number';

  /// On every event after a campaign (project) is selected: its type
  /// (the project's `projectType`).
  static const campaignType = 'campaign_type';

  // ---- Values --------------------------------------------------------------

  /// `module` for screens outside any module (login, home, profile, ...).
  static const appModule = 'APP';

  /// `to` when the user goes back to the home screen.
  static const home = 'HOME';

  /// `direction` of a step that opened a screen.
  static const forward = 'forward';

  /// `direction` of a step back to an earlier screen.
  static const back = 'back';

  /// `direction` of a data share this device sent.
  static const send = 'send';

  /// `direction` of a data share this device received.
  static const receive = 'receive';

  /// `network_type` when back on Wi-Fi.
  static const wifi = 'wifi';

  /// `network_type` when back on mobile data.
  static const mobile = 'mobile';

  /// `connectivity` while on Wi-Fi or mobile data.
  static const connectionOnline = 'online';

  /// `connectivity` while on neither.
  static const connectionOffline = 'offline';
}
