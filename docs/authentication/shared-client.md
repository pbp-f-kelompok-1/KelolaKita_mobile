# Shared Django session client

The account client uses the implemented Django REST routes under
`/api/v1/accounts/`. Set `API_BASE_URL` to the Django origin when building
or running Flutter. The server contract is in the sibling backend's
`docs/accounts/api-contract.md`.

## Ownership and requests

`AccountApi` owns one `AccountTransport`. The transport owns the current
masked CSRF token and a cookie store scoped to the configured scheme, host,
and port. The app shell creates one account controller; account widgets never
read cookies or store passwords.

```dart
final account = AccountApi();
final currentUser = await account.restore();
final updated = await account.updateProfile({'phone_number': '08123456789'});
final response = await account.transport.request(
  'GET', '/api/v1/pengajuan/', requiresSession: true,
);
```

The shared `request` method accepts only same-origin absolute paths. Use
`jsonBody` and `unsafe: true` for writes. Set `requiresSession: true` for
protected routes. Listen to `onSessionExpired` when a module needs to react
to an `authentication_required` response. The account controller currently
handles its own expiry. Other modules have **not** adopted this transport.
Public Education requests remain independent.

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
browser storage entry is only a restoration marker.

Confirmed logout or deactivation clears local cookies and the masked token.
Switch accounts by explicitly logging out, bootstrapping CSRF, then logging
in. An existing session receives `already_authenticated` from Django.
Network interruption during a write has an uncertain outcome; check
`GET me/` or deliberately reauthenticate before choosing a recovery action.
The client does not infer deactivation from a rejected session alone.

## Local integration

Use the sibling Django checkout containing the merged account API:

```powershell
..\KelolaKita\env\Scripts\python.exe -B tool/account_test_server.py --backend C:\pbpkelompok\KelolaKita --port 8765
flutter test --no-pub --dart-define=ACCOUNT_TEST_URL=http://127.0.0.1:8765 test/integration/account_django_test.dart
```

The harness binds loopback, forces an in-memory SQLite database, uses
temporary media, and blocks outbound connections. Use only synthetic data.
It does not test production PWS, HTTPS, cross-origin Flutter Web cookies,
Android network reachability, or release signing. Production requires a
verified HTTPS/proxy, trusted-origin, cookie, and CORS configuration.
