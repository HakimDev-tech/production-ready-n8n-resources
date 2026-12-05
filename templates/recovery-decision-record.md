# Side-effect recovery decision record

Use this record when an execution fails after an external action may have started, when a retry is requested, or when a partial operation must be resumed. It is not a substitute for the operation ledger or the destination system's audit history.

**Default rule:** if the destination outcome is unknown, do not blindly retry a consequential write.

## 1. Identify the logical operation

- Incident ID:
- Workflow name and ID:
- n8n execution ID:
- Stable provider event ID:
- Delivery-attempt ID (if available; transport-level diagnostic only):
- Business operation key:
- Entity / destination record:
- Operation type:
- Detection time:
- Decision owner:

## 2. Establish what is known

- Last confirmed workflow step:
- Last confirmed external side effect:
- Request sent? Yes / No / Unknown
- Destination response received? Yes / No
- Destination result: Confirmed / Rejected / Unknown
- Idempotency key, if supported:
- Destination lookup key:
- Operation-ledger state:
- Evidence reviewed:

Do not infer that a request was not applied merely because n8n recorded a timeout or lost its connection.

## 3. Reconcile with the destination

| Check | Result | Evidence |
|---|---|---|
| Destination queried using stable operation key | Found / Not found / Inconclusive | |
| Returned object matches intended target | Yes / No / Unknown | |
| Payload or material fields match approved intent | Yes / No / Unknown | |
| Provider confirms idempotency-key behavior | Yes / No / N/A | |
| A competing or later operation exists | Yes / No / Unknown | |

If the destination cannot provide a reliable answer, preserve the unknown state and escalate. Do not convert uncertainty into a failure classification for convenience.

## 4. Choose one controlled action

- [ ] **Mark complete:** destination confirms the intended effect exists and matches.
- [ ] **Retry:** destination confirms no effect exists, and retry is safe under the provider contract or idempotency design.
- [ ] **Resume next step:** prior side effects are durably confirmed; continue only from the first incomplete step.
- [ ] **Compensate:** a separately authorized corrective action is required.
- [ ] **Manual review:** evidence is inconclusive or the action is consequential.
- [ ] **Stop:** continued processing could increase harm.

Reason for decision:

Conditions checked before retry or resume:

- [ ] Retry budget and elapsed-time budget remain available.
- [ ] Operation key is unchanged.
- [ ] Payload matches the intended operation.
- [ ] No stale worker still owns or can safely continue the operation.
- [ ] Approval remains valid where required.
- [ ] Destination-specific idempotency and retention semantics are understood.
- [ ] The action will not repeat already confirmed side effects.

## 5. Execute and verify

- Authorized operator:
- Action taken:
- Action timestamp:
- Outbound request / provider reference:
- Destination result:
- Updated operation-ledger state:
- Final business outcome:
- Verification evidence:

## 6. Close and prevent recurrence

- Customer / business impact:
- Root cause or current hypothesis:
- Was the incident detected before a user reported it? Yes / No
- Was the recovery procedure accurate? Yes / No
- Required workflow or policy change:
- Required test to prevent recurrence:
- Owner:
- Due date:
- Retention / deletion date:
