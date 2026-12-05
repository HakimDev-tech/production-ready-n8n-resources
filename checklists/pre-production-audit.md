# Pre-production audit — client automation

Use this checklist during a review. Mark an item N/A only with a short reason. A checked item means evidence exists; it does not mean the reviewer merely believes the control is present.

## Business and ownership
- [ ] Business purpose and expected outcome are documented.
- [ ] Business owner and technical operator are named.
- [ ] Impact of missing, incorrect, and duplicate execution is assessed.
- [ ] Support window and escalation path are agreed.

## Inputs and identity
- [ ] Trigger authentication and authorization are configured.
- [ ] Required input fields and types are validated.
- [ ] A stable logical record key is available where deduplication is required.
- [ ] Duplicate and out-of-order delivery behavior is understood.
- [ ] Untrusted text and files are treated as untrusted data.

## External effects
- [ ] All external writes and irreversible actions are inventoried.
- [ ] Repeatability is documented for each side effect.
- [ ] Idempotency keys or destination-side uniqueness are used where available.
- [ ] Ambiguous timeout outcomes have a reconciliation procedure.
- [ ] High-impact actions have an approval gate where required.

## Failure and recovery
- [ ] Errors are classified as transient, permanent, ambiguous, data-quality, business-rule, or capacity-related.
- [ ] Retry count, delay, and total time budget are bounded.
- [ ] Permanent failures do not enter an automatic retry loop.
- [ ] Recovery does not blindly replay completed side effects.
- [ ] A manual repair and replay procedure has been tested.

## AI and resource budgets
- [ ] AI output is validated against a defined schema or business contract.
- [ ] Model calls, input/output size, tool calls, and total execution time are bounded.
- [ ] Fan-out, batch size, concurrency, and accepted volume have explicit limits.
- [ ] Cost per successful business outcome is estimated or measured.
- [ ] Budget thresholds have an owner and a defined response.
- [ ] AI-dependent behavior has representative evaluation cases where relevant.
- [ ] Cache keys and invalidation rules are explicit where caching is used.

## Observability
- [ ] Failed executions create actionable alerts.
- [ ] Alerts include safe execution and business correlation identifiers.
- [ ] Business-level checks detect silent outcome failures.
- [ ] Alert delivery failure has a documented fallback.
- [ ] Execution data retention is appropriate for troubleshooting and privacy.

## Security and privacy
- [ ] Credentials use least privilege.
- [ ] Secrets are not embedded in workflow JSON, code, or logs.
- [ ] Sensitive fields are minimized in stored execution data and alerts.
- [ ] Access to execution history and incident records is restricted.
- [ ] Retention and deletion expectations are documented.

## Testing and handover
- [ ] Happy path has been tested.
- [ ] Invalid input and provider failure paths have been tested.
- [ ] Duplicate delivery has been tested where relevant.
- [ ] Ambiguous external request outcome has been tested or simulated.
- [ ] Volume, latency, and timeout assumptions are documented.
- [ ] Workflow version, n8n version, and deployment mode are recorded.
- [ ] Client handover includes ownership, limitations, and recovery instructions.

**Release decision:** GO / GO WITH CONDITIONS / NO-GO  
**Reviewer:**  
**Date:**  
**Evidence location:**  
**Open risks and conditions:**
