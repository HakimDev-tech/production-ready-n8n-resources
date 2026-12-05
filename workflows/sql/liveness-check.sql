-- Run this query from an independent monitoring system.
-- Expected schedule: every 15 minutes. Alert threshold below: 45 minutes.
-- The monitor must treat a missing row as unhealthy and must not depend on n8n.

WITH expected(sync_name) AS (
    VALUES ('customer-records'::text)
),
observed AS (
    SELECT
        e.sync_name,
        s.last_attempt_at,
        s.last_success_at,
        s.last_error_class
    FROM expected e
    LEFT JOIN sync_checkpoints s USING (sync_name)
)
SELECT
    sync_name,
    last_attempt_at,
    last_success_at,
    last_error_class,
    now() AS checked_at,
    CASE
        WHEN last_success_at IS NULL THEN 'never_succeeded'
        WHEN last_success_at < now() - interval '45 minutes' THEN 'stale'
        WHEN last_error_class IS NOT NULL THEN 'last_attempt_failed'
        ELSE 'healthy'
    END AS health
FROM observed;
