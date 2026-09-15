// Pure rules for crash reports: what may leave the device, and how many
// non-fatal reports a session may send. No Flutter or plugin imports, so it
// can be copied out and checked with `dart run` (reports/platform.md).
//
// Crash reports must carry no personal data. Error text is written by
// developers and by libraries (PostgREST, GoTrue, Dart exceptions), so it can
// still echo a value a user typed. Emails, phone-like digit runs, bearer
// tokens, JWTs and secret query parameters (`qr=`, `token=`...) are masked
// before anything is sent. This lowers the risk; it cannot prove a message
// clean.

/// Longest text sent as an exception or reason. Crashlytics truncates keys
/// and values at 1024 characters, and log text is capped separately.
const int kCrashTextMaxLength = 4000;

/// Distinct non-fatal reports allowed per app session. An error logged in a
/// loop (a retrying fetch, a video that keeps failing) would otherwise send
/// one report per iteration over the platform channel.
const int kNonFatalReportsPerSession = 25;

final RegExp _email = RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}');
final RegExp _jwt = RegExp(r'eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]*');
final RegExp _bearer = RegExp(r'(bearer\s+)[A-Za-z0-9._~+/=\-]+', caseSensitive: false);
final RegExp _secretParam = RegExp(
  r'((?:access_token|refresh_token|id_token|token|apikey|api_key|qr|code|password)=)[^&\s"]+',
  caseSensitive: false,
);
// Ten or more digits, optionally led by '+' and split by spaces or dashes:
// Egyptian mobiles (01xxxxxxxxx, +20 1xx xxx xxxx) and other long numbers.
// Not preceded or followed by a letter, digit or dash, so the digit groups
// of a UUID survive.
final RegExp _phone = RegExp(r'(?<![0-9A-Za-z\-])\+?\d(?:[ \-]?\d){9,}(?![0-9A-Za-z\-])');
final RegExp _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// [text] with personal data and secrets masked, cut to [kCrashTextMaxLength].
String scrubForCrashReport(String text) {
  var out = text
      .replaceAll(_jwt, '<jwt>')
      .replaceAllMapped(_bearer, (m) => '${m[1]}<token>')
      .replaceAllMapped(_secretParam, (m) => '${m[1]}<redacted>')
      .replaceAll(_email, '<email>')
      .replaceAll(_phone, '<number>');
  if (out.length > kCrashTextMaxLength) {
    out = '${out.substring(0, kCrashTextMaxLength)}...';
  }
  return out;
}

/// The Crashlytics user identifier for a signed-in user: the Supabase auth
/// uuid, and nothing else. Anything that is not a uuid (null, an email, a
/// legacy id) clears the identifier instead.
String crashUserIdentifier(String? userId) {
  final id = userId?.trim() ?? '';
  return _uuid.hasMatch(id) ? id : '';
}

/// The `route` custom key: GoRouter's matched route template (for example
/// `/product/:id`), never the concrete location, so no ids or query values
/// (a table's `qr=` token) reach the report.
String crashRouteKey(String? fullPath) {
  final path = (fullPath ?? '').trim();
  if (path.isEmpty) return '(none)';
  final noQuery = path.split('?').first;
  return noQuery.length > 200 ? noQuery.substring(0, 200) : noQuery;
}

/// Admits each distinct non-fatal report once, up to [maxPerSession].
class NonFatalBudget {
  NonFatalBudget({this.maxPerSession = kNonFatalReportsPerSession});

  final int maxPerSession;
  final Set<String> _seen = <String>{};

  /// Whether a report with this [key] may be sent now.
  bool admit(String key) {
    if (_seen.length >= maxPerSession) return false;
    return _seen.add(key);
  }
}
