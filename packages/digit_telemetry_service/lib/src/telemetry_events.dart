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

  // ---- Property keys -------------------------------------------------------

  /// Module the event belongs to, e.g. `HOUSEHOLDSTRATEGY`, or [appModule].
  static const module = 'module';

  /// Screen key, e.g. `HOUSEHOLD/beneficiaryLocation`.
  static const screen = 'screen';

  /// `navigated`: the screen that was left.
  static const from = 'from';

  /// `navigated`: the screen that came to the top, or [home].
  static const to = 'to';

  /// `navigated`: [forward] or [back].
  static const direction = 'direction';

  /// `navigated`: seconds spent on `from`, paused while in the background.
  static const secondsOnScreen = 'seconds_on_screen';

  /// `action`: the widget's name (`analytics.id`, else `fieldName`, ...).
  static const widget = 'widget';

  /// `action`: the widget's kind, e.g. `button`.
  static const widgetType = 'widget_type';

  /// `action`: the action types the tap runs, joined with commas.
  static const actionTypes = 'action_types';

  /// `app_started`: seconds from launch until the app was ready.
  static const seconds = 'seconds';

  // ---- Values --------------------------------------------------------------

  /// `module` for screens outside any module (login, home, profile, ...).
  static const appModule = 'APP';

  /// `to` when the user goes back to the home screen.
  static const home = 'HOME';

  /// `direction` of a step that opened a screen.
  static const forward = 'forward';

  /// `direction` of a step back to an earlier screen.
  static const back = 'back';
}
