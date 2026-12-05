# Production release record

Use one record per production release. Link evidence to the exact workflow export or version that was tested and deployed. Do not store secret values here.

## Release identity

- Release ID:
- Client / project:
- Workflow name and stable ID:
- Artifact filename:
- Artifact SHA-256:
- n8n version:
- Deployment mode and plan:
- Environment:
- Release date and time (with timezone):
- Change owner:
- Approver:

## Change summary

- Intended behavior change:
- Reason for change:
- Affected workflows / sub-workflows:
- Affected credentials or scopes:
- Affected external systems:
- Data model or schema changes:
- Backward-compatibility notes:

## Acceptance criteria

| ID | Observable criterion | Evidence location | Result | Reviewer |
|---|---|---|---|---|
| AC-01 | | | Pass / Fail / N/A | |
| AC-02 | | | Pass / Fail / N/A | |
| AC-03 | | | Pass / Fail / N/A | |

## Test evidence

| Test class | Cases executed | Environment / dependency | Result | Evidence |
|---|---|---|---|---|
| Valid and invalid inputs | | | | |
| Duplicate and concurrent delivery | | | | |
| Timeout and ambiguous outcomes | | | | |
| Authentication and authorization | | | | |
| Retry limits and exhaustion | | | | |
| Alert and liveness monitoring | | | | |
| Volume, latency, and resource limits | | | | |
| AI evaluation, if applicable | | | | |
| Recovery and rollback | | | | |

Record test data provenance and whether any production data was used. Remove or mask personal and secret data from evidence.

## Production configuration verification

- [ ] Correct credentials are configured; no secret values are included in this record.
- [ ] Least-privilege scopes are confirmed.
- [ ] Environment-specific URLs and IDs are correct.
- [ ] Timezone and trigger schedule are correct.
- [ ] Webhook URLs and authentication are correct.
- [ ] Workflow activation state is intentional.
- [ ] Error workflow assignment is correct.
- [ ] Resource limits, retention, and alert thresholds are correct.
- [ ] Only the intended workflow version can perform production writes.

## Operational readiness

- Incident owner:
- Business owner:
- Technical / platform owner:
- Support window:
- Alert destination:
- Runbook:
- Known limitations:
- Accepted residual risks:
- Recovery / disable procedure:
- Rollback authority:

## Deployment record

- Deployment start:
- Deployment completion:
- Artifact actually deployed:
- Artifact SHA-256 verified:
- Initial health / liveness result:
- Initial business outcome verification:
- Monitoring window:
- Deviations observed:

## Decision

- [ ] GO
- [ ] GO WITH CONDITIONS
- [ ] NO-GO

Conditions or blockers:

| Condition | Owner | Due date | Blocks release? | Closure evidence |
|---|---|---|---|---|
| | | | Yes / No | |

- Final approver:
- Decision timestamp:
- Next review date:

## Post-release review

- Actual volume:
- Failure and unknown-outcome counts:
- Duplicate rate:
- Cost per confirmed business outcome:
- Incidents and user-reported issues:
- Difference from expected behavior:
- Corrective actions:
- Review owner and date:
