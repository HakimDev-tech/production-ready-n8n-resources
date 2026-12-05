# Workflow test plan

Use one copy of this template per workflow or logically independent business process. Replace examples with the client's actual acceptance criteria and test environment.

## Test context

- Workflow name and ID:
- Business owner:
- Technical owner:
- n8n version:
- Deployment mode:
- Environment:
- Workflow version / commit:
- Test date:
- Tester:
- External systems and sandbox accounts:
- Known environment limitations:

## Business contract

- Intended business outcome:
- Trigger and source:
- Logical operation key:
- Required input fields:
- Expected output or destination state:
- External side effects:
- Retry policy:
- Idempotency/reconciliation strategy:
- Approval requirements:
- Expected volume and latency:
- Data retention constraints:

## Test cases

| ID | Category | Input / condition | Expected result | Actual result | Evidence | Pass / fail |
|---|---|---|---|---|---|---|
| T-01 | Happy path | Valid representative input | One correct business outcome | | | |
| T-02 | Validation | Missing required field | Rejected before side effects | | | |
| T-03 | Duplicate | Same logical event delivered twice | No unintended duplicate effect | | | |
| T-04 | Concurrency | Same operation processed concurrently | One logical operation owner | | | |
| T-05 | Transient failure | Retryable dependency failure | Bounded retry and expected recovery | | | |
| T-06 | Permanent failure | Invalid request or authorization | Stops without pointless retry | | | |
| T-07 | Ambiguous outcome | Destination may have accepted a timed-out write | Reconciliation before retry | | | |
| T-08 | Partial completion | Failure after an earlier side effect | Confirmed steps are not repeated | | | |
| T-09 | AI validation | Invalid or out-of-policy model output | Rejected or routed to review | | | |
| T-10 | Approval | Unauthorized, rejected, or expired approval | Protected action does not execute | | | |
| T-11 | Capacity | Volume exceeds accepted limit | Backpressure or controlled rejection | | | |
| T-12 | Alerting | Controlled execution failure | Actionable alert reaches owner | | | |
| T-13 | Scheduled overlap | Two schedule runs start before the first finishes | One lease owner processes the page; the other exits without fetching; stale owners cannot write or advance the cursor | | | |
| T-14 | Source contract types | Return null, string, boolean, negative, fractional, or unsafe source_version values; overlong IDs/names/statuses/cursors; and blank IDs/names/statuses | Invalid records are rejected; no projection write or cursor advancement occurs | | | |
| T-15 | Database privilege boundary | Connect with each workflow role and attempt access outside its grant set | Each role can perform only its documented workflow operations; the approval function owner has only the required column grants (including UPDATE(enabled) solely for FOR SHARE), callback role cannot directly read or mutate approval tables, and liveness role remains read-only | | | |
| T-16 | Equal-version source conflict | Existing source_id returned with same source_version but changed timestamp/name/status | Page rejected with source_version_conflict; projection and cursor unchanged | | | |
| T-17 | Approval snapshot immutability | Attempt to update request identity/action/payload/fingerprint/requester/expiry after insert | Database trigger rejects the update; original approved snapshot remains unchanged | | | |
| T-18 | Database source-version invariant | Insert a negative or greater-than-9007199254740991 source_version directly into sync_projection | CHECK constraint rejects the row; existing projection data is unchanged | | | |
| T-19 | Authorization revocation race | Run an approval decision concurrently with disabling the actor/action authorization row | The shared row lock serializes the operations: a revocation committed first denies the decision; a decision that locks first completes before revocation | | | |
| T-20 | Webhook JWT boundary | Submit missing token, invalid signature/algorithm, expired/future-`nbf` token, and correctly signed tokens with invalid application claims | Webhook rejects missing/invalid cryptographic tokens before workflow execution with the documented status; claim-validation branch returns 401 for verified tokens that violate the application contract | | | |

Add or remove cases according to the workflow's risk. Do not mark a case as passed without recording the evidence used to verify the destination state.

## Results and release decision

- Total cases:
- Passed:
- Failed:
- Blocked:
- Not run:
- Critical defects:
- Accepted residual risks:
- Follow-up actions and owners:

**Release decision:** GO / GO WITH CONDITIONS / NO-GO  
**Approver:**  
**Date:**  
**Evidence location:**
