-- Production-Ready n8n companion workflow schema
-- PostgreSQL reference schema. Review privileges, retention, indexes, and data
-- classification for the target client before applying.
-- Do not run this against n8n's own internal database.

BEGIN;

-- This reference schema is designed for a dedicated database and the public
-- schema. Run it as the database/schema administrator, not as an n8n role.
SET LOCAL search_path = public, pg_catalog;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

CREATE TABLE IF NOT EXISTS lead_intake_events (
    event_id       text PRIMARY KEY,
    payload_hash   text NOT NULL,
    email          text NOT NULL,
    company        text NOT NULL,
    normalized_payload jsonb NOT NULL,
    received_at    timestamptz NOT NULL DEFAULT now(),
    last_seen_at   timestamptz NOT NULL DEFAULT now()
);

-- Rename the earlier reference column when upgrading an existing example database.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
         WHERE table_schema = current_schema()
           AND table_name = 'lead_intake_events'
           AND column_name = 'raw_payload'
    ) AND NOT EXISTS (
        SELECT 1 FROM information_schema.columns
         WHERE table_schema = current_schema()
           AND table_name = 'lead_intake_events'
           AND column_name = 'normalized_payload'
    ) THEN
        ALTER TABLE lead_intake_events RENAME COLUMN raw_payload TO normalized_payload;
    END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS lead_intake_events_received_at_idx
    ON lead_intake_events (received_at DESC);

CREATE TABLE IF NOT EXISTS approval_requests (
    approval_id           text PRIMARY KEY,
    operation_key         text NOT NULL UNIQUE,
    action_type           text NOT NULL,
    target_reference      text NOT NULL,
    payload_snapshot      jsonb NOT NULL,
    payload_fingerprint   text NOT NULL,
    requested_by          text NOT NULL,
    requested_at          timestamptz NOT NULL DEFAULT now(),
    expires_at            timestamptz NOT NULL,
    status                text NOT NULL CHECK (
        status IN (
            'pending', 'approved', 'rejected', 'expired', 'cancelled',
            'executing', 'executed', 'execution_unknown', 'invalidated'
        )
    ),
    approver_id           text,
    decided_at            timestamptz,
    execution_owner       text,
    execution_generation  bigint NOT NULL DEFAULT 0,
    execution_started_at  timestamptz,
    destination_reference text,
    executed_at           timestamptz,
    decision_reason       text
);

-- Once inserted, the request identity, action, payload, fingerprint, requester,
-- request time, and expiry form the approval snapshot and cannot be edited.
-- A changed action requires a new approval request.
CREATE OR REPLACE FUNCTION prevent_approval_snapshot_mutation()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $function$
BEGIN
    IF ROW(
        NEW.approval_id, NEW.operation_key, NEW.action_type, NEW.target_reference,
        NEW.payload_snapshot, NEW.payload_fingerprint, NEW.requested_by,
        NEW.requested_at, NEW.expires_at
    ) IS DISTINCT FROM ROW(
        OLD.approval_id, OLD.operation_key, OLD.action_type, OLD.target_reference,
        OLD.payload_snapshot, OLD.payload_fingerprint, OLD.requested_by,
        OLD.requested_at, OLD.expires_at
    ) THEN
        RAISE EXCEPTION USING
            ERRCODE = 'check_violation',
            MESSAGE = 'approval_snapshot_immutable';
    END IF;
    RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS approval_requests_snapshot_immutable ON approval_requests;
CREATE TRIGGER approval_requests_snapshot_immutable
    BEFORE UPDATE ON approval_requests
    FOR EACH ROW
    EXECUTE FUNCTION public.prevent_approval_snapshot_mutation();

REVOKE ALL ON FUNCTION public.prevent_approval_snapshot_mutation() FROM PUBLIC;

CREATE INDEX IF NOT EXISTS approval_requests_pending_expiry_idx
    ON approval_requests (expires_at)
    WHERE status = 'pending';

CREATE TABLE IF NOT EXISTS approval_authorizations (
    actor_id     text NOT NULL,
    action_type  text NOT NULL,
    enabled      boolean NOT NULL DEFAULT true,
    PRIMARY KEY (actor_id, action_type)
);

-- This table is an explicitly local demonstration sink. It is NOT a substitute
-- for a transactional outbox and destination-side idempotency for remote APIs.
CREATE TABLE IF NOT EXISTS approval_demo_effects (
    operation_key     text PRIMARY KEY,
    approval_id       text NOT NULL UNIQUE
                      REFERENCES approval_requests (approval_id),
    payload_snapshot  jsonb NOT NULL,
    created_at        timestamptz NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION apply_demo_approval(
    p_approval_id text,
    p_decision    text,
    p_actor_id    text,
    p_reason      text
)
RETURNS TABLE (
    outcome               text,
    result_operation_key  text,
    result_reference      text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, pg_temp
AS $function$
DECLARE
    v_request record;
    v_effect  record;
    v_reference text;
BEGIN
    IF p_decision IS NULL OR p_decision NOT IN ('approved', 'rejected') THEN
        RETURN QUERY SELECT 'invalid_decision'::text, NULL::text, NULL::text;
        RETURN;
    END IF;

    SELECT approval_id, operation_key, action_type, payload_snapshot, expires_at, status
      INTO v_request
      FROM approval_requests
     WHERE approval_id = p_approval_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN QUERY SELECT 'not_found'::text, NULL::text, NULL::text;
        RETURN;
    END IF;

    IF v_request.status <> 'pending' THEN
        RETURN QUERY SELECT 'expired_or_not_pending'::text,
                            v_request.operation_key, NULL::text;
        RETURN;
    END IF;

    IF v_request.expires_at <= clock_timestamp() THEN
        UPDATE approval_requests
           SET status = 'expired'
         WHERE approval_id = p_approval_id
           AND status = 'pending';

        RETURN QUERY SELECT 'expired_or_not_pending'::text,
                            v_request.operation_key, NULL::text;
        RETURN;
    END IF;

    -- Hold the authorization row stable until this decision commits. A concurrent
    -- disable/delete waits, so revocation cannot race past an in-flight decision.
    PERFORM 1
      FROM approval_authorizations aa
     WHERE aa.actor_id = p_actor_id
       AND aa.action_type = v_request.action_type
       AND aa.enabled = true
     FOR SHARE;

    IF NOT FOUND THEN
        RETURN QUERY SELECT 'not_authorized'::text,
                            v_request.operation_key, NULL::text;
        RETURN;
    END IF;

    IF p_decision = 'rejected' THEN
        UPDATE approval_requests
           SET status = 'rejected',
               approver_id = p_actor_id,
               decided_at = clock_timestamp(),
               decision_reason = left(coalesce(p_reason, ''), 1000)
         WHERE approval_id = p_approval_id
           AND status = 'pending';

        RETURN QUERY SELECT 'rejected'::text,
                            v_request.operation_key, NULL::text;
        RETURN;
    END IF;

    UPDATE approval_requests
       SET status = 'executing',
           approver_id = p_actor_id,
           decided_at = clock_timestamp(),
           decision_reason = left(coalesce(p_reason, ''), 1000),
           execution_owner = 'approval-demo-function',
           execution_generation = execution_generation + 1,
           execution_started_at = clock_timestamp()
     WHERE approval_id = p_approval_id
       AND status = 'pending';

    INSERT INTO approval_demo_effects (
        operation_key,
        approval_id,
        payload_snapshot
    )
    VALUES (
        v_request.operation_key,
        v_request.approval_id,
        v_request.payload_snapshot
    )
    ON CONFLICT (operation_key) DO NOTHING;

    SELECT approval_id, payload_snapshot
      INTO v_effect
      FROM approval_demo_effects
     WHERE operation_key = v_request.operation_key;

    IF NOT FOUND
       OR v_effect.approval_id <> v_request.approval_id
       OR v_effect.payload_snapshot IS DISTINCT FROM v_request.payload_snapshot
    THEN
        RAISE EXCEPTION
            'Demo effect identity conflict for operation key %',
            v_request.operation_key;
    END IF;

    v_reference := 'demo:' || v_request.operation_key;

    UPDATE approval_requests
       SET status = 'executed',
           destination_reference = v_reference,
           executed_at = clock_timestamp(),
           execution_owner = NULL
     WHERE approval_id = p_approval_id
       AND status = 'executing'
       AND execution_owner = 'approval-demo-function';

    RETURN QUERY SELECT 'executed'::text,
                        v_request.operation_key, v_reference;
END;
$function$;

REVOKE ALL ON FUNCTION apply_demo_approval(text, text, text, text) FROM PUBLIC;

CREATE TABLE IF NOT EXISTS sync_checkpoints (
    sync_name          text PRIMARY KEY,
    cursor_value       text NOT NULL,
    last_attempt_at    timestamptz,
    last_success_at    timestamptz,
    last_error_class   text,
    lease_owner        text,
    lease_expires_at   timestamptz,
    lease_generation   bigint NOT NULL DEFAULT 0,
    CONSTRAINT sync_checkpoints_lease_pair
        CHECK ((lease_owner IS NULL) = (lease_expires_at IS NULL)),
    CONSTRAINT sync_checkpoints_lease_generation_nonnegative
        CHECK (lease_generation >= 0)
);

-- Add lease fields to databases created from the earlier reference schema.
ALTER TABLE sync_checkpoints
    ADD COLUMN IF NOT EXISTS lease_owner text,
    ADD COLUMN IF NOT EXISTS lease_expires_at timestamptz,
    ADD COLUMN IF NOT EXISTS lease_generation bigint NOT NULL DEFAULT 0;

-- Existing installations may already have a nullable generation column.
-- Normalize only NULL generations to the initial generation, then enforce the invariant.
UPDATE public.sync_checkpoints
   SET lease_generation = 0
 WHERE lease_generation IS NULL;
ALTER TABLE public.sync_checkpoints
    ALTER COLUMN lease_generation SET DEFAULT 0,
    ALTER COLUMN lease_generation SET NOT NULL;

-- Preserve lease invariants when upgrading an earlier checkpoint table.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_constraint
         WHERE conrelid = 'public.sync_checkpoints'::regclass
           AND conname = 'sync_checkpoints_lease_pair'
    ) THEN
        ALTER TABLE public.sync_checkpoints
            ADD CONSTRAINT sync_checkpoints_lease_pair
            CHECK ((lease_owner IS NULL) = (lease_expires_at IS NULL)) NOT VALID;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_constraint
         WHERE conrelid = 'public.sync_checkpoints'::regclass
           AND conname = 'sync_checkpoints_lease_generation_nonnegative'
    ) THEN
        ALTER TABLE public.sync_checkpoints
            ADD CONSTRAINT sync_checkpoints_lease_generation_nonnegative
            CHECK (lease_generation >= 0) NOT VALID;
    END IF;
END;
$$;

ALTER TABLE public.sync_checkpoints
    VALIDATE CONSTRAINT sync_checkpoints_lease_pair;
ALTER TABLE public.sync_checkpoints
    VALIDATE CONSTRAINT sync_checkpoints_lease_generation_nonnegative;

CREATE TABLE IF NOT EXISTS sync_projection (
    source_id          text PRIMARY KEY,
    source_version     bigint NOT NULL CONSTRAINT sync_projection_source_version_safe_range CHECK (source_version BETWEEN 0 AND 9007199254740991),
    source_updated_at  timestamptz NOT NULL,
    name               text NOT NULL,
    status             text NOT NULL,
    synced_at          timestamptz NOT NULL DEFAULT now()
);

-- Preserve the JavaScript safe-integer source-version contract when upgrading an older schema.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM pg_catalog.pg_constraint
         WHERE conrelid = 'public.sync_projection'::regclass
           AND conname = 'sync_projection_source_version_safe_range'
    ) THEN
        ALTER TABLE public.sync_projection
            ADD CONSTRAINT sync_projection_source_version_safe_range
            CHECK (source_version BETWEEN 0 AND 9007199254740991);
    END IF;
END;
$$;

-- Security-definer deployment requirements:
-- The function runs with its owner's privileges. Its search_path places
-- pg_temp last explicitly; do not remove that entry or trust writable schemas.
-- Revoke CREATE on public from untrusted roles before using this function.
--
-- Provision separate roles as a database administrator (adapt names if needed):
-- Privilege/group roles: never use these as direct login credentials.
-- CREATE ROLE approval_function_owner NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE n8n_approval_callback NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE n8n_lead_intake NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE n8n_sync_worker NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE sync_liveness_monitor NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
--
-- Separate login identities for n8n credentials (set passwords interactively
-- with psql's \password command; never put plaintext passwords in SQL files):
-- CREATE ROLE n8n_approval_callback_login LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE n8n_lead_intake_login LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE n8n_sync_worker_login LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- CREATE ROLE sync_liveness_monitor_login LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
-- GRANT n8n_approval_callback TO n8n_approval_callback_login;
-- GRANT n8n_lead_intake TO n8n_lead_intake_login;
-- GRANT n8n_sync_worker TO n8n_sync_worker_login;
-- GRANT sync_liveness_monitor TO sync_liveness_monitor_login;
-- Set LOGIN-role passwords through the database/secret-management procedure;
-- never place password values in this file or the repository.
--
-- Restrict the trusted schema, then grant schema access to the intended roles:
-- REVOKE CREATE ON SCHEMA public FROM PUBLIC;
-- GRANT USAGE ON SCHEMA public TO approval_function_owner,
--     n8n_approval_callback, n8n_lead_intake, n8n_sync_worker,
--     sync_liveness_monitor;
-- Set an explicit trusted lookup path for every workflow/monitor login;
-- pg_temp is last so temporary relations cannot shadow public tables.
-- ALTER ROLE n8n_approval_callback SET search_path = pg_catalog, public, pg_temp;
-- ALTER ROLE n8n_lead_intake SET search_path = pg_catalog, public, pg_temp;
-- ALTER ROLE n8n_sync_worker SET search_path = pg_catalog, public, pg_temp;
-- ALTER ROLE sync_liveness_monitor SET search_path = pg_catalog, public, pg_temp;
--
-- Workflow 01: insert new events, update only last_seen_at on duplicates,
-- and read only the columns used by its conflict predicate and RETURNING:
-- GRANT INSERT (event_id, payload_hash, email, company, normalized_payload),
--       UPDATE (last_seen_at),
--       SELECT (event_id, payload_hash)
--     ON lead_intake_events TO n8n_lead_intake;
--
-- Workflow 03: the worker owns checkpoint claims/updates and versioned upserts.
-- The liveness monitor is read-only and does not share the worker credential:
-- GRANT SELECT, INSERT, UPDATE ON sync_checkpoints TO n8n_sync_worker;
-- GRANT SELECT (source_id, source_version, source_updated_at, name, status, synced_at),
--       INSERT (source_id, source_version, source_updated_at, name, status, synced_at),
--       UPDATE (source_version, source_updated_at, name, status, synced_at)
--     ON sync_projection TO n8n_sync_worker;
-- GRANT SELECT (sync_name, last_attempt_at, last_success_at, last_error_class)
--     ON sync_checkpoints TO sync_liveness_monitor;
--
-- Workflow 02: the function owner is not the owner of the tables and receives
-- only the operations used by the function:
-- GRANT SELECT (approval_id, operation_key, action_type, payload_snapshot, expires_at, status,
--               execution_owner, execution_generation),
--       UPDATE (status, approver_id, decided_at, decision_reason, execution_owner,
--               execution_generation, execution_started_at, destination_reference, executed_at)
--     ON approval_requests TO approval_function_owner;
-- FOR SHARE requires UPDATE privilege on at least one column. Grant only
-- the enabled column for this lock check; the function never updates it.
-- GRANT SELECT (actor_id, action_type, enabled),
--       UPDATE (enabled)
--     ON approval_authorizations TO approval_function_owner;
-- GRANT SELECT (operation_key, approval_id, payload_snapshot),
--       INSERT (operation_key, approval_id, payload_snapshot)
--     ON approval_demo_effects TO approval_function_owner;
-- GRANT EXECUTE ON FUNCTION public.prevent_approval_snapshot_mutation()
--     TO approval_function_owner;
-- Ownership transfer requires a superuser, or a migration role that can
-- SET ROLE to approval_function_owner. The migration role must also own the
-- function before transferring it. PostgreSQL requires the new owner
-- to have CREATE on the function schema at transfer time; grant it temporarily:
-- GRANT CREATE ON SCHEMA public TO approval_function_owner;
-- ALTER FUNCTION public.apply_demo_approval(text, text, text, text)
--     OWNER TO approval_function_owner;
-- REVOKE CREATE ON SCHEMA public FROM approval_function_owner;
-- REVOKE ALL ON FUNCTION public.apply_demo_approval(text, text, text, text) FROM PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.apply_demo_approval(text, text, text, text)
--     TO n8n_approval_callback;
--
-- Do not grant LOGIN to the function-owner role. The callback role can invoke
-- the function with any actor_id argument, so its credential is itself a trusted
-- approval capability and must remain private to n8n. None of the workflow roles
-- should receive privileges on another workflow's tables. If CONNECT was
-- revoked from PUBLIC on the database, grant CONNECT separately to each role.
-- Review schema ownership, existing grants, default privileges, and row-level
-- security before deployment. These statements are a template; this schema
-- file does not create roles or apply these grants.

COMMIT;
