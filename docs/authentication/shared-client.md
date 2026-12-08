# Shared Django session client

The account client uses the implemented Django REST routes under
`/api/v1/accounts/`. Set `API_BASE_URL` to the Django origin when building
or running Flutter. The server contract is in the sibling backend's
`docs/accounts/api-contract.md`.

## Ownership and requests

`AccountApi` owns one `AccountTransport`. The transport owns the current
masked CSRF token and a cookie store scoped to the configured scheme, host,
and port. The app shell creates one account controller; account widgets never
read cookies or store passwords. Other modules may consume its read-only
`AuthenticationStateView` after coordinating ownership with the shell:

```dart
void onAccountChanged(AuthenticationStateView account) {
  if (account.authStatus == AuthStatus.authenticated) {
    final username = account.profile!.username;
    // Load data scoped to this confirmed account.
  } else {
    // Clear account-scoped UI data on expiry, logout or deactivation.
  }
}
account.addListener(() => onAccountChanged(account));
```

`initial`, `restoring`, `guest`, `authenticated`, `unavailable`, and `expired`
are separate states. `profile` is visible only after server verification.
`unavailable` means session status is unknown; retry with
`AccountController.retrySession()` when connectivity returns. The `operation`
field distinguishes restoration, login, registration, refresh, update,
logout, password change, and deactivation. The view has no mutation or
credential methods. Module owners must unsubscribe their listeners.

```dart
// Schedule receives the shell's transport through its AccountController.
final response = await accountController.api.transport.request(
  'GET', '/api/v1/jadwal/', requiresSession: true,
);
```

The shared `request` method accepts only same-origin absolute paths. Use
`jsonBody` and `unsafe: true` for writes. Set `requiresSession: true` for
protected routes. Listen to `AuthenticationStateView` for authentication
changes. The controller owns the transport's single `onSessionExpired`
callback and notifies its listeners.

Schedule (Penyetoran & Penjemputan) has adopted this transport.
`SchedulePage` receives the shell's `AccountController`, and `ScheduleApi`
sends every `/api/v1/jadwal/` request with `requiresSession: true`.
`AccountException` failures become `ScheduleException`. The page shows a sign-in
prompt to guests and expired sessions without requesting schedules. It waits
during session restoration. It loads for `authenticated` and also for
`unavailable`, where Django decides. A different verified username discards
the previous schedules before reloading. If `authentication_required` arrives
inside the form or detail flow, Schedule returns to the tab and discards
unsent input. Other modules have **not** adopted this transport. Public
Education requests remain independent.

Education's staff authentication is a separate teammate-owned flow. Do not
silently share or replace its identity with an ordinary account session.
Coordinate that integration with the Education owner.

## CSRF and lifecycle

`AccountApi` bootstraps `GET csrf/` before anonymous registration/login.
`AccountTransport` coalesces concurrent bootstrap calls and sends the
returned masked token in `X-CSRFToken` on unsafe JSON requests. Native
requests also send the corresponding CSRF cookie. Registration/login replace
the token with the fresh success token; password change keeps it and replaces
the rotated session cookie. A `csrf_failed` response remains distinct from
`authentication_required`; callers can invoke
`account.transport.refreshCsrf()` before a deliberate retry. The client
never automatically replays an uncertain write.

Native cookies are persisted through `SecureSessionStore` only when the
server provides an expiry. Browser-close sessions remain memory-only.
The store key includes the API origin. Cookie path, Secure, expiry, Max-Age,
rotation, and deletion are checked before native forwarding. On Flutter Web,
`BrowserClient.withCredentials` uses browser-managed cookies; HttpOnly
session cookies are never read into Dart or copied to local storage. The
browser storage entry is only a restoration marker. Web restoration checks
`GET me/` even if the marker is absent, because browser cookies may outlive
local storage. Without a marker, `authentication_required` means guest;
with a marker, it means the remembered session expired. Browser cookies are
scoped by host/domain and path, subject to cookie attributes and browser policy.
Independent HTTP clients can therefore share a browser session. Dart generation
checks guard native cookie and storage writes. Browsers can still apply a late
`Set-Cookie` response independently of Dart state.

Confirmed logout or deactivation clears local cookies and the masked token.
Switch accounts by explicitly logging out, bootstrapping CSRF, then logging
in. An existing session receives `already_authenticated` from Django.
Network interruption during a write has an uncertain outcome; check
`GET me/` or deliberately reauthenticate before choosing a recovery action.
The client does not infer deactivation from a rejected session alone.

## Account settings

Open **Profil → Pengaturan akun** to edit verified profile details, change the
password, or deactivate the account. The settings and security routes follow
the identity that opened them. Security forms discard their input if the
verified session is interrupted. The **Periksa sesi** action checks the session
without sending the password or deactivation request again.

Password change leaves the current session authenticated after HTTP 204.
Deactivation requires the current password and explicit acknowledgment. HTTP
204 clears account credentials and returns to the guest profile. Validation
errors stay with their fields, CSRF errors allow deliberate resubmission, and
eligibility is determined by Django. Pending submissions and dates from today
onward can block closure. A schedule's displayed completion status does not
determine closure eligibility. Deactivation preserves related records.

## Local integration

Use the sibling Django checkout containing the merged account API:

```powershell
..\KelolaKita\env\Scripts\python.exe -B tool/account_test_server.py --backend C:\pbpkelompok\KelolaKita --port 8765
flutter test --no-pub --concurrency=1 --dart-define=ACCOUNT_TEST_URL=http://127.0.0.1:8765 --reporter=expanded
```

The harness binds loopback, forces an in-memory SQLite database, uses
temporary media, and blocks outbound connections. Use only synthetic data.
It does not test production PWS, HTTPS, cross-origin Flutter Web cookies,
Android network reachability, or release signing. Production requires a
verified HTTPS/proxy, trusted-origin, cookie, and CORS configuration.

## Release handoff

- The Flutter client already uses the eight DRF operations. The migration
  status and example transport interface in Django's `docs/accounts/flutter-integration.md`
  describe an earlier handoff. Use the Django API contract for the wire format
  and this guide for the Flutter interfaces.
- The Section 08 REST lifecycle passed with the local Django checkout
  (`1fbaa17`) and the newer Django candidate (`4aaaa7b`). The candidate's
  Penanganan changes leave Accounts and Schedule source intact. The candidate
  passed 404 Django tests, the system check, and the migration dry run in
  isolation. Verify the deployed backend revision before testing live PWS.
- Accounts and Education both read `API_BASE_URL`. It has no bundled fallback
  host. Verify the actual HTTPS origin, `/api/v1/accounts/` availability, and
  proxy, cookie, CSRF, and CORS behavior before using that origin in a release.
  An Android release uses native HTTP and origin-scoped account cookies. The
  debug-only local HTTP exception does not apply to that release.
- The current Submission destination renders sample data. Schedule uses the
  shared ordinary-user session on `module/penyetoran-dan-penjemputan`.
  Coordinate account-state and credential sharing with the Submission owner
  before treating that tab as an end-to-end flow.
  Education staff keeps its native credential store separate. On the same
  Django host, staff and ordinary-user browser requests can use the same
  `sessionid`, so verify the accepted behavior with the Education owner.
- Confirm an Android SDK and CI runner, application ID, signing, and native
  Location permission declarations with the team. The release variant currently
  uses debug signing. Physical-device and live PWS smoke tests, plus an
  interactive browser password change on a disposable account, remain pending.

On the approved build runner, substitute the team-verified PWS hostname in
these release commands. The value is the HTTPS origin, with no API path.

```powershell
$pwsOrigin = 'https://<verified-pws-hostname>'
flutter build web --release --dart-define="API_BASE_URL=$pwsOrigin"
flutter build apk --release --dart-define="API_BASE_URL=$pwsOrigin"
```

The current Android Gradle configuration produces a debug-signed APK even with
`--release`. A distribution APK requires the team-owned release signing config.
