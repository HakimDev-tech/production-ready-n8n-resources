# Client handover checklist

Use this checklist to transfer a workflow to the people who will own its business outcome and technical operation. A checked item means the client has received the information and knows where it is maintained.

## 1. Workflow inventory
- [ ] Workflow name and stable ID are recorded.
- [ ] Business purpose and expected outcome are documented.
- [ ] Trigger type, schedule, and expected volume are documented.
- [ ] Current workflow version and release date are recorded.
- [ ] n8n version and deployment mode are recorded.
- [ ] External systems, APIs, and sub-workflows are listed.

## 2. Configuration and access
- [ ] Required credentials are listed by provider and purpose; secret values are excluded.
- [ ] Required scopes and permissions are documented.
- [ ] Credential owner and renewal process are named.
- [ ] Environment-specific variables and URLs are documented.
- [ ] Access to the workflow and execution history is assigned appropriately.
- [ ] Development and production differences are documented.

## 3. Reliability behavior
- [ ] Required input fields and validation rules are documented.
- [ ] Duplicate-delivery and idempotency strategy is documented.
- [ ] Retryable and non-retryable failures are listed.
- [ ] Attempt, delay, and elapsed-time limits are documented.
- [ ] Ambiguous side-effect outcomes have a reconciliation procedure.
- [ ] Human approval rules and authorized approvers are documented.
- [ ] Known limitations and unsupported cases are explicit.

## 4. Operations
- [ ] Error notification channel and owner are identified.
- [ ] Business-level monitoring signals and thresholds are documented.
- [ ] Dashboard and execution links are provided.
- [ ] Incident record location is provided.
- [ ] Runbook includes safe first checks and escalation steps.
- [ ] Manual recovery procedure has been demonstrated.
- [ ] Backup, restore, and platform maintenance owners are identified.
- [ ] Execution data and business-record retention policies are documented.

## 5. Testing and release evidence
- [ ] Acceptance criteria are supplied.
- [ ] Happy-path test results are supplied.
- [ ] Invalid-input and dependency-failure test results are supplied.
- [ ] Duplicate and ambiguous-outcome test results are supplied where relevant.
- [ ] AI evaluation results are supplied where relevant.
- [ ] Approval-path test results are supplied where relevant.
- [ ] Known test limitations are documented.
- [ ] Release and rollback/disable procedure is supplied.

## 6. Ownership and support boundaries
- [ ] Business owner is named.
- [ ] Technical workflow owner is named.
- [ ] n8n platform owner is named.
- [ ] Incident responder is named.
- [ ] Data and privacy owner is named.
- [ ] Production change approver is named.
- [ ] Included support period and scope are documented.
- [ ] Third-party API/model changes and future enhancements are identified as change requests unless otherwise agreed.

## 7. Acceptance

**Client business owner:**  
**Client technical owner:**  
**Delivery owner:**  
**Handover date:**  
**Workflow version:**  
**Outstanding risks accepted by:**  
**Open actions and due dates:**  

Handover is not complete while the client cannot identify who owns credentials, incidents, and recovery decisions.
