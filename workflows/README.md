> **Release status — 5 December 2026:** The workflow exports have passed static JSON and connection-reference checks only. They have not been imported into n8n, executed against PostgreSQL, or validated against a live API. Workflow 01 previously returned HTTP 200 with an empty body for invalid input in a local runtime check; the source response path was revised, but the runtime issue remains unresolved until verified on the target instance. Treat these files as teaching fixtures, not production-ready drop-ins.

# Reference workflows

These files are teaching artifacts for *Production-Ready n8n*. They are intentionally inactive and contain no credentials. They are not production-ready drop-ins. Every reader configures their own credentials after import; the author's personal credentials are never part of the downloadable resources.

## Compatibility target and verification status

- Workflow node versions are authored against the n8n 2.x node family, with the export targeting the node versions listed below.
- Intended compatibility baseline: n8n 2.45.6. This is a target for import testing, **not a claim that import or runtime tests have been run**.
- Node versions in the exports: Webhook 2.1, Code 2, IF 2.2, Postgres 2.6, Respond to Webhook 1.4, Schedule Trigger 1.3, HTTP Request 4.3.
- The files are structurally valid JSON. n8n import, credential configuration, database execution, and runtime behavior remain unverified until tested on the target instance.
- Apply [sql/schema.sql](sql/schema.sql) to a dedicated application database before configuring the examples. Do not use n8n's internal database.
- The SQL file creates a local demonstration side-effect sink for Workflow 02. It does not make remote API calls atomic.
- The approval function is `SECURITY DEFINER`; its `search_path` explicitly puts `pg_temp` last. Assign ownership to a dedicated non-superuser `NOLOGIN` role, grant that owner only the required table operations, revoke PUBLIC execution, grant only EXECUTE to the callback role, and revoke untrusted CREATE access to the trusted schema. The SQL file includes a commented grant template; it does not create roles, set login passwords, or apply those grants. Set login secrets through the database/secret-management procedure, never in the repository. The template also sets each workflow login's search path to `pg_catalog, public, pg_temp` so temporary relations cannot shadow the reference tables.

## Common installation procedure

1. Create a dedicated PostgreSQL database for the examples. This reference schema deliberately creates its objects in `public`; do not apply it to a shared application database or an arbitrary custom schema without adapting all object references, search paths, workflow queries, and grants. Run the schema as the database/schema administrator. Do not grant any n8n role superuser privileges. Check the server version with `SHOW server_version;` and confirm it is supported by the Postgres node in the exact n8n release you deploy.
2. Review and apply `sql/schema.sql`. It sets the migration search path to `public` and revokes `CREATE` on that schema from `PUBLIC` inside the transaction. Provision separate NOLOGIN privilege roles and LOGIN identities for Workflow 01 (`n8n_lead_intake` / `n8n_lead_intake_login`), Workflow 02 (`n8n_approval_callback` / `n8n_approval_callback_login`), and Workflow 03 (`n8n_sync_worker` / `n8n_sync_worker_login`) using the commented template at the end of the schema. The liveness monitor gets its own read-only role and login (`sync_liveness_monitor` / `sync_liveness_monitor_login`). Keep `approval_function_owner` NOLOGIN. Do not use privilege roles as direct credentials or reuse a broad owner/migration credential in n8n.
3. Import one JSON file through the n8n Editor's **Import from File** command.
4. Assign each workflow its matching LOGIN identity as its own least-privilege PostgreSQL credential: `n8n_lead_intake_login`, `n8n_approval_callback_login`, and `n8n_sync_worker_login`. Run the liveness query with `sync_liveness_monitor_login`. The login identities inherit privileges from their matching NOLOGIN roles.
5. Configure the trigger's authentication and any source credentials before activation.
6. Keep the workflow inactive while configuring. Run the acceptance tests against a disposable database and test endpoints.
7. Record the exact n8n release, node versions, credential setup, test evidence, and workflow export hash in the production release record before any client deployment.

n8n exports include credential names and IDs when credentials are configured. These examples intentionally omit credential objects; configure them after import and never commit exported secrets or client-specific credential identifiers.

---

## 01 — Idempotent lead intake

**File:** `01-idempotent-lead-intake.json`

### Purpose

Accept a lead event, validate a small contract, derive a stable payload fingerprint, and persist the event under a unique provider event ID before returning HTTP 202. A repeated event with the same normalized business fields is acknowledged without creating another logical row. Reusing the event ID with different normalized data returns HTTP 409.

### Request contract

```json
{
  "event_id": "provider-event-000184",
  "email": "alex@example.test",
  "company": "Northstar Workshop",
  "source": "website"
}
```

The workflow lowercases and trims the email, trims company/source text, and performs a basic email-shape check before hashing. That regular expression is not a complete RFC mailbox validator and does not establish that an address exists or can receive mail. The fingerprint covers the normalized email, company, and source fields—not arbitrary request metadata. Extend the canonicalization rules deliberately if the business contract changes.

### Required configuration

- Assign a **Header Auth** credential to the Webhook node. Use a dedicated secret shared with the sending system; rotate it and keep it out of the workflow JSON.
- Assign a PostgreSQL credential to the Postgres node.
- Keep the webhook behind HTTPS. Restrict ingress at the reverse proxy or network layer where possible.
- Confirm that the sender retries with the same `event_id` after a timeout.
- The fingerprint Code node imports Node.js `crypto`. On self-hosted n8n, allow only this built-in module with `NODE_FUNCTION_ALLOW_BUILTIN=crypto`; when task runners are enabled, set the variable in the task-runner environment rather than only on the main n8n process. Restart the relevant processes after changing the environment. See the official [Enable modules in Code node](https://docs.n8n.io/deploy/host-n8n/configure-n8n/basic-configuration/configuration-examples/enable-modules-in-code-node.md) guide. If the hosting environment does not let you configure this allowlist, replace the hashing step with a supported native or external implementation before using the workflow.

### Side effects and guarantees

- One durable row per `event_id`, enforced by the PostgreSQL primary key.
- The database stores the canonical normalized fields used for fingerprinting, not the original raw HTTP body. Email and company remain personal/business data; define access, retention, and deletion rules for the target client.
- A duplicate with the same fingerprint updates only `last_seen_at`.
- The same key with a different fingerprint does not overwrite the original row and returns 409.
- The workflow does not create a CRM record or send a message. It is a durable intake boundary; a separate outbox/worker should own downstream side effects.

### Failure behavior

| Condition | Result |
|---|---|
| Invalid body | HTTP 400; no database write |
| New event or matching duplicate | HTTP 202 |
| Same event ID with different normalized data | HTTP 409 |
| PostgreSQL unavailable or query fails | HTTP 503; caller may retry with the same event ID |
| Webhook authentication fails | n8n rejects the request before the workflow runs |

The PostgreSQL node's empty-result behavior is handled with `alwaysOutputData`. The invalid-input branch now returns a literal JSON error body and an explicit HTTP 400 response. An earlier local run nevertheless produced HTTP 200 with an empty body for an invalid request; this source correction removes the dynamic response-body dependency, but that historical runtime anomaly is not certified as resolved without observing the target instance. Verify the exact 400 status/body before activating the webhook.

### Acceptance tests

1. Submit a valid event; expect 202 and one row.
2. Submit the identical event again; expect 202 and still one row.
3. Submit the same event ID with a changed company; expect 409 and the original row unchanged.
4. Submit a malformed email, missing event ID, or non-string/empty `source` value; expect 400 and no row.
5. Disable database connectivity and submit a valid event; expect a non-success response (503 if the Postgres node routes its error output as configured).
6. Submit without the configured auth header; expect an authentication rejection before workflow execution.
7. Send two concurrent requests with the same event ID and same payload; expect one logical row and no conflicting payload.
8. Send two concurrent requests with the same event ID but different payloads; expect one winner and one conflict, never silent overwrite.

---

## 02 — Approval-controlled demo action

**File:** `02-approval-controlled-demo-action.json`

### Purpose

Receive an approval decision from a trusted approval gateway, validate JWT claims, check the actor's action-specific authorization in PostgreSQL, and apply the decision once. Approval writes a row to `approval_demo_effects` and marks the request executed in the same database transaction. Rejection records the decision without creating an effect.

### Important boundary

This is a **database-local demonstration effect**, not a remote refund, email, deletion, or CRM update. Its value is that the approval decision and demonstration effect can be committed in one PostgreSQL transaction. A remote side effect cannot be made atomic by wrapping a PostgreSQL function around an HTTP call.

For a real external action, use a transactional outbox or durable operation ledger, destination-side idempotency where supported, and reconciliation for unknown outcomes. Do not replace the demo insert with a remote HTTP request and assume the same atomicity.

### Request contract

The webhook body contains:

```json
{
  "approval_id": "approval-00042",
  "decision": "approved",
  "reason": "Reviewed the exact proposed change."
}
```

The actor ID is taken from the verified JWT `sub` claim, never from the request body. The workflow also checks `iss`, `aud`, numeric `iat` and `exp`, a maximum five-minute token lifetime, the `approval:decide` scope, and an `approval_id` claim bound to the request. In the `Verify Claims and Decision` Code node, replace both `expectedIssuer` and `expectedAudience` with the exact values issued by the reader's trusted identity provider. Configure the Webhook node's JWT Auth credential to verify signatures with that provider's trusted key and an explicitly accepted algorithm. The credential and the Code node must agree on the issuer/audience contract; a correctly signed token with mismatched claims is rejected. Set both `expectedIssuer` and `expectedAudience` in the Code node; changing only the issuer is insufficient.

**Credential trust boundary:** the PostgreSQL function does not verify JWTs. It trusts the actor ID supplied by the n8n workflow after webhook authentication and claim checks. Anyone who obtains the callback database credential can call the function directly and supply the ID of any actor authorized for that action. Keep this credential private to n8n, restrict database network access, and treat its exposure as an approval-system compromise. If that threat is in scope, move identity verification into a separately trusted service or add a database-verifiable signed identity proof; EXECUTE-only table isolation does not prevent actor impersonation by a credential holder.

### Seed a test approval

The callback receives an existing `pending` request; it does not create one. After applying the schema, create a disposable test request and grant one test actor permission:

```sql
INSERT INTO approval_requests (
    approval_id, operation_key, action_type, target_reference,
    payload_snapshot, payload_fingerprint, requested_by, expires_at, status
)
VALUES (
    'approval-00042',
    'operation-00042',
    'crm.update',
    'crm-record-1001',
    '{"status":"qualified"}'::jsonb,
    'illustrative-fingerprint-not-a-real-hash',
    'requester-01',
    now() + interval '15 minutes',
    'pending'
);

INSERT INTO approval_authorizations (actor_id, action_type)
VALUES ('reviewer-17', 'crm.update');
```

The JWT used for the callback must identify `reviewer-17` in its `sub` claim and include the required issuer, audience, expiry, and scope claims. These values are test fixtures, not a recommended identity-provider configuration.

### Required configuration

- Configure JWT Auth on the Webhook node. Signature verification must be performed by the n8n credential, not by trusting decoded claims alone.
- Replace both `expectedIssuer` and `expectedAudience` constants in the Code node with the exact values from the reader's trusted identity provider. Configure the gateway to issue that audience and the `approval:decide` scope.
- Provision the `approval_function_owner` and `n8n_approval_callback` roles using the commented least-privilege template at the end of `sql/schema.sql`. Assign the function to the non-login owner. The SQL template grants it SELECT on only the approval-request columns it reads and UPDATE on only the decision/execution columns it changes; authorization and demo-effect access is also column-scoped. The function owner receives `UPDATE (enabled)` on `approval_authorizations` only because PostgreSQL requires UPDATE on at least one column for `SELECT ... FOR SHARE`; the function does not change that table. The callback login receives no authorization-table privileges. The trigger rejects later changes to the immutable request snapshot. Give the n8n credential role `USAGE` on the schema and `EXECUTE` on the function only; do not grant it direct table privileges. The function uses `pg_temp` last in its fixed `search_path`.
- Seed `approval_authorizations` with the actors and action types that may be approved.
- Create `pending` approval records only through a trusted request-creation path. The callback workflow does not create approval requests.

### Failure behavior

| Condition | Result |
|---|---|
| Missing bearer token | HTTP 401 from the Webhook node before workflow execution |
| Invalid JWT signature/algorithm, expired token, or future `nbf` | HTTP 403 from the Webhook node before workflow execution |
| Verified JWT missing/violating the required issuer, audience, subject, expiry-presence, or scope contract | HTTP 401 from the workflow's claim-validation node |
| Invalid callback body | HTTP 400 |
| Actor lacks action-specific permission | HTTP 403 |
| Approval unknown | HTTP 404 |
| Expired, cancelled, already decided, or otherwise non-pending request | HTTP 409 |
| Approved request | HTTP 200 with a demo destination reference |
| Rejected request | HTTP 200 with rejected status |
| Database/function failure | HTTP 503 |

The function locks the approval row, checks expiry with PostgreSQL's wall-clock timestamp after the lock is acquired, and takes a shared lock on the matching enabled authorization row so a concurrent revocation serializes with the decision. It then writes the demo effect under a unique operation key and records completion in one transaction. A database exception rolls the transaction back. The unique operation key prevents a second demo effect for the same logical operation.

### Acceptance tests

1. Seed a pending approval and an authorized actor; submit an approved decision with a valid JWT; expect one demo effect and status `executed`.
2. Submit the same callback again; expect 409 and no second effect.
3. Submit a rejected decision; expect status `rejected` and no effect row.
4. Submit an expired approval; expect 409 and no effect.
5. Submit an actor with no authorization row or with `enabled = false`; expect 403. The workflow trims the verified JWT subject before the lookup.
6. Submit a correctly signed JWT with the wrong issuer, audience, scope, a missing/blank subject, or no `exp`; expect the workflow to return 401. Submit a request without a bearer token; expect 401 before workflow execution. Submit a token with an invalid signature/algorithm, expired `exp`, or future `nbf`; expect the Webhook node to reject it with 403 before workflow execution. A non-numeric `exp` is rejected by JWT verification before the Code node.
7. Attempt to change an existing request's `approval_id`, `operation_key`, `action_type`, `target_reference`, `payload_snapshot`, `payload_fingerprint`, `requested_by`, `requested_at`, or `expires_at`; expect the `approval_snapshot_immutable` trigger to reject the update.
8. Submit two concurrent decisions for one approval; expect at most one state transition and one effect.
9. Force a database exception during the function; verify that both the state transition and demo effect roll back.
10. Call the SQL function directly with a null or unsupported decision; expect `invalid_decision` and no state transition or demo effect.

---

## 03 — Scheduled API sync with checkpoint

**File:** `03-scheduled-api-sync.json`

### Purpose

Poll one source API every 15 minutes, claim a durable database lease so overlapping runs cannot process the same checkpoint concurrently, drain a bounded cursor-paginated snapshot, validate and aggregate every page, upsert records using a monotonic source version, and advance the durable cursor only after all pages are committed while the same lease owner and generation remain valid.

### Required source API contract

Replace `https://api.example.invalid/v1/records` with the source endpoint. It must accept `updated_after` (an RFC 3339 watermark) and `limit=500`. Subsequent requests also include `page_token`, using the token returned by the previous page. Each page must follow this response contract:

```json
{
  "records": [
    {
      "id": "source-1001",
      "source_version": 12,
      "updated_at": "2026-12-05T09:15:00Z",
      "name": "Example record",
      "status": "active"
    }
  ],
  "has_more": true,
  "next_page_token": "opaque-token-for-next-page",
  "next_cursor": "2026-12-05T09:30:00Z"
}
```

On the final page, return `has_more: false` and set `next_page_token` to `null` or omit it. Every page in one snapshot must return the same `next_cursor`; it is the durable RFC 3339 watermark committed only after all pages are processed. The HTTP Request node uses n8n's built-in cursor pagination, waits 500 ms between page requests, and is capped at 20 requests per execution. If the source still reports `has_more: true` at that ceiling, the workflow fails closed and does not advance the durable cursor. The run accepts at most 500 records per page and 10,000 records in total.

The source must guarantee stable snapshot pagination: records must not appear behind an already-issued page token, and the watermark must represent a consistent completed window. It must define cursor inclusivity, stable ordering, deletion semantics, and source-version semantics. Page tokens must be unique within a snapshot. This reference workflow performs inserts/updates only; it does not consume deletion events or tombstones and must not be treated as a complete mirror when source-side deletions matter. Add an explicit tombstone contract and idempotent delete/soft-delete handling before using it for that purpose. Each record's `source_version` must be a non-negative safe JSON integer (not a numeric string, boolean, null, or fractional value); the database also enforces the same non-negative safe-integer range. `updated_at` must be a calendar-valid RFC 3339 timestamp with an explicit `Z` or numeric UTC offset. IDs must be non-empty, at most 200 characters, and have no surrounding whitespace; names must be non-empty after trimming and at most 500 characters; statuses must be non-empty after trimming and at most 100 characters. `next_cursor` must be a non-empty RFC 3339 timestamp of at most 500 characters and must not regress relative to the stored watermark. A repeated `source_version` must represent the same timestamp instant, name, and status; equal-version payload conflicts are rejected rather than silently skipped. The workflow aggregates all pages before writing and advancing the cursor. The upsert and checkpoint update are separate database transactions; replay safety, rather than cross-node atomicity, protects the gap between them. If a concurrent execution already owns the lease, the workflow exits before making an API request and returns `status: sync_skipped_lease_held`; this is a deliberate skip, not a successful synchronization. Lease acquisition, expiry checks, and checkpoint advancement use PostgreSQL wall-clock time. See the official [n8n HTTP Request pagination documentation](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.httprequest/).

### Required configuration

- Assign a PostgreSQL credential to all Postgres nodes.
- Replace the invalid source URL and configure the HTTP Request node's Header Auth credential (or the provider's required authentication).
- Set the initial cursor in `sync_checkpoints` to a provider-supported value before activation. The epoch value is only a placeholder.
- Set the workflow timezone deliberately. The export uses UTC.
- The export sets a 20-minute workflow execution timeout, shorter than the 30-minute database lease. Confirm the effective timeout in the target deployment (including any instance-level override) and keep node-level timeouts bounded.
- Confirm the source supports safe repeatable GET requests, that `source_version` increases monotonically per record, and that equal versions are immutable representations of the same record state.
- If the workflow reports `sync_skipped_lease_held`, another execution owns the checkpoint lease; no source fetch or cursor advancement occurred. Do not treat that execution as a completed sync.
- Keep this workflow as the sole writer to its `sync_projection` rows. Its lease serializes executions that use this checkpoint; any independent writer must participate in the same lease/fencing protocol or it can race the equal-version conflict check. The database also enforces that lease owner and expiry are either both set or both null, and that the fencing generation never becomes negative.

### Retry and recovery semantics

- The HTTP GET has a finite retry configuration: `maxTries: 3`, with a fixed 1.5-second wait. Verify the exact attempt count in the target n8n release.
- The GET is safe to repeat only if the provider documents it as read-only and repeatable.
- The fixed retry setting is not `Retry-After` aware and does not classify permanent HTTP errors before retrying. Do not use it unchanged for an API whose 4xx/429 behavior requires differentiated handling.
- Database upserts are idempotent for the same record ID and source version. Older versions do not overwrite newer versions.
- The projection upsert and checkpoint advancement are separate PostgreSQL node executions, not one cross-node transaction. The cursor advances only after the upsert query and version/lease guard succeed; the workflow then verifies that the checkpoint update returned the expected row before treating the run as successful. The checkpoint update is fenced by the lease owner, generation, and unexpired lease. The sanitized failure path preserves the safe failure classes `sync_lease_lost`, `source_version_conflict`, and `upsert_result_invalid` instead of collapsing them into one generic status. If the upsert commits but checkpoint advancement fails, the next owner replays the same source window; the version-aware upsert is designed to make that replay safe. This is replay-safe sequencing, not an atomic commit across both nodes.
- A scheduled run that cannot claim the lease exits without fetching. The upsert query locks and rechecks the lease row against PostgreSQL's wall clock before writing, so a lease that expires while the query is waiting cannot authorize a stale write. A newer generation also fences any older execution. A stale run may still finish a read request, but its database write and cursor update are rejected.
- If checkpoint advancement fails or the lease expires, the next owner may replay the same page; the version-aware upsert makes that replay safe.
- A failed source fetch, invalid source contract, failed upsert, or failed checkpoint update routes to a sanitized error-class update. Detailed provider errors remain in restricted execution diagnostics; do not copy raw response bodies or credentials into the checkpoint table. If PostgreSQL itself is unavailable, the failure update may also fail; the independent monitor remains the fallback.

### Independent liveness requirement

The schedule cannot prove its own liveness. If the scheduler or n8n instance stops, this workflow cannot emit its own missed-run alert.

Run [sql/liveness-check.sql](sql/liveness-check.sql) from an independent monitoring system on a separate failure domain (for example, an external monitor or a separate host's scheduled database check). For this example, the expected cadence is 15 minutes and the alert threshold is 45 minutes since the last successful checkpoint. Adjust both values to the business calendar and source SLA. Treat a missing checkpoint row as unhealthy.

The external monitor must alert through a channel that does not depend solely on this n8n instance.

### Acceptance tests

1. Run the workflow manually against a test endpoint; verify the page is validated and records are upserted.
2. Run the same page again; verify no duplicate records and no stale overwrite.
3. Return a lower source version for an existing record; verify the stored version and values remain unchanged.
4. Return a malformed record (including a string, null, boolean, negative, or fractional `source_version`, an unsafe integer, a timestamp without an explicit timezone or with an impossible calendar date, an ID with surrounding whitespace, or a blank ID/name/status), duplicate ID anywhere across the snapshot, a non-advancing or regressing durable cursor, more than 500 records on any page, or more than 10,000 records across the run; verify the cursor does not advance and a sanitized contract-failure class is recorded when PostgreSQL remains available.
5. Return an existing record with the same `source_version` but a different timestamp, name, or status; expect `source_version_conflict`, no projection update, and no cursor advancement.
6. Make the source return a transient failure; verify the configured retry budget is bounded and the failure class is recorded after exhaustion.
7. Make the source unavailable after a prior success; verify `last_success_at` remains unchanged and the independent liveness query eventually reports stale.
8. Force the upsert query to fail; verify the cursor does not advance and `destination_upsert_failed` is recorded when PostgreSQL remains available.
9. Force cursor advancement to fail or return no row after a successful upsert; verify the run is not reported as successful, the failure class is recorded when possible, and replay does not regress or duplicate records.
10. Trigger or start two scheduled executions close together; verify only one claims the lease and the other exits without fetching.
11. Hold the first run beyond its lease or simulate a stale owner; verify it cannot upsert records or advance the cursor after a newer generation has claimed ownership.
12. Stop n8n or disable the workflow; verify the independent monitor still detects the stale checkpoint and sends an alert.
13. Attempt to insert a negative or greater-than-`9007199254740991` `source_version` directly into `sync_projection`; expect the database CHECK constraint to reject it.
14. Return a three-page snapshot with unique page tokens and a stable `next_cursor`; verify all pages are upserted and the durable cursor advances once.
15. Return a repeated/cyclic page token, a changing snapshot watermark, or a regressing durable cursor; expect failure with no cursor advancement.
16. Return `has_more: true` on the twentieth response; expect the request ceiling to stop the run and the durable cursor to remain unchanged.

---

## Version-sensitive references

- [n8n Webhook node](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/)
- [n8n Code node](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.code/)
- [n8n Postgres node and query parameters](https://docs.n8n.io/integrations/builtin/app-nodes/n8n-nodes-base.postgres/)
- [n8n Schedule Trigger and timezone behavior](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.scheduletrigger/)
- [n8n execution timeout settings](https://docs.n8n.io/deploy/host-n8n/configure-n8n/basic-configuration/configuration-examples/configure-workflow-timeouts/)
- [n8n Export and import](https://docs.n8n.io/build/manage-workflows/export-and-import/)
- [n8n Wait node](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.wait/)

The workflows remain reference templates until imported and tested against a recorded n8n release and target database.