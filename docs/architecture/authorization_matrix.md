# CountyPay authorization matrix

This matrix defines the v1 data scope. Every authenticated query is county-scoped from the active database user record; a client-supplied county or role is never authoritative.

| Role | Ward scope | Transaction scope | User scope | Payments and sync |
|---|---|---|---|---|
| Officer | Assigned ward only | Own transactions | Own profile | May create collections, initiate a payment for an owned transaction, and upload/read own sync state |
| Supervisor | Assigned ward only; assignment is required | Transactions in assigned ward | Users assigned to that ward | Read-only oversight; cannot create collections or change payment outcomes |
| CFO | All wards in assigned county | County transactions | County users | Read-only oversight; cannot assert payment outcomes |
| Admin | All wards in assigned county | County transactions | County users | Administrative access remains county-bound; payment outcomes still require trusted provider evidence |

## Route consequences

- `GET /users` is limited to supervisors, CFOs, and admins. Supervisors receive users in their assigned ward; CFOs and admins receive county users.
- `GET /users/{userId}` permits officers to read themselves, supervisors to read users in their ward, and CFOs/admins to read county users.
- Officers and supervisors see only their assigned ward in ward lookup. CFOs and admins see the county's ward list.
- Transaction listing and detail are own-only for officers, ward-only for supervisors, and county-wide for CFO/admin. Transaction creation and sync upload are officer-only.
- Dashboard summary follows transaction scope. The API has no client-writable payment-status route.
- Service lookup is county-scoped and available to authenticated roles. Service and account administration stays unavailable in v1 until the Step 6 administrative workflows are implemented and reviewed.
- Socket authorization reloads role, county, ward, and auth version from PostgreSQL. Account deactivation, password changes, and scope changes invalidate or disconnect existing sockets. Transaction event payloads go only to the collecting officer, its ward supervisor room, or county CFO/admin rooms; payer details are never broadcast to county rooms.

Users without a required ward assignment are denied supervisor/officer ward operations. An admin is scoped to the county attached to the bootstrap account; there is no cross-county API bypass.
