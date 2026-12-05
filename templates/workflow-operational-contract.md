# Workflow operational contract

Complete this before implementation or before accepting a workflow into production. Record N/A with a reason. Do not leave a critical field implicit.

## Identity and ownership

- Workflow name:
- Workflow ID:
- Client / business unit:
- Business owner:
- Technical owner:
- Incident owner:
- Environment:
- n8n version and deployment mode:
- Planned release date:

## Business outcome

- What business result must occur?
- What counts as confirmed completion?
- What is the impact of a missed operation?
- What is the impact of an incorrect operation?
- What is the impact of a duplicate operation?
- What is the impact of a delayed operation?
- Which actions are irreversible or difficult to compensate?

## Trigger and input contract

- Trigger type and source:
- Source authentication method:
- Stable provider event ID (if supplied by the source):
- Delivery-attempt ID (if supplied; diagnostic identity, not a deduplication key):
- Logical business operation key:
- Required fields and types:
- Optional fields:
- Validation and rejection rules:
- Expected volume and peak volume:
- Expected event ordering:
- Duplicate-delivery behavior:
- Input retention and privacy constraints:

## Processing and dependencies

| Step | System / node | Input contract | Output contract | External side effect? | Failure class |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |

- Provider rate limits and retry semantics:
- Timeout and latency expectations:
- Required credential scopes:
- Data residency or privacy constraints:
- Model/provider and prompt versions, if applicable:

## Reliability controls

- Retryable failures:
- Non-retryable failures:
- Maximum attempts:
- Maximum elapsed time:
- Delay and backoff policy:
- Idempotency/deduplication boundary:
- Destination-side idempotency support:
- Reconciliation procedure for ambiguous outcomes:
- Durable operation-state location:
- Approval policy and authorized approvers:
- Resource and cost budgets:
- Backpressure or overload behavior:
- Business-level monitoring signals:
- Alert channel and escalation path:

## Recovery and support

- Safe first diagnostic action:
- Manual recovery procedure:
- Conditions that prohibit replay:
- Rollback / disable procedure:
- Backup and restore owner:
- Support window:
- Out-of-scope maintenance and change requests:

## Acceptance criteria

| ID | Condition / input | Expected business outcome | Evidence required | Owner |
|---|---|---|---|---|
| AC-01 | | | | |
| AC-02 | | | | |
| AC-03 | | | | |
| AC-04 | | | | |

## Risk acceptance

- Open risks:
- Compensating controls:
- Risks accepted by:
- Acceptance date:
- Review date:

**Business owner approval:**  
**Technical owner approval:**  
**Delivery owner:**  
