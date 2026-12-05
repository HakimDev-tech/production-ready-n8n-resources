# Workflow cost model

Use this worksheet to estimate and then measure the cost of one business outcome. Keep provider prices and plan assumptions dated; they change. Mark every value as measured, allocated, or estimated.

## 1. Scope and unit

- Workflow:
- Business outcome being costed:
- Reporting period:
- Expected monthly volume:
- Peak volume:
- Successful outcomes in the period:
- n8n version and deployment model:
- Model/provider configuration:
- Pricing source and date checked:

Do not use executions as the unit when one execution can process multiple business records. Choose the unit the client actually values: one qualified lead, processed invoice, synchronized account, or completed ticket.

## 2. Per-unit consumption

| Resource | Unit | Expected per business operation | Maximum / bounded value | Measured value | Notes |
|---|---|---:|---:|---:|---|
| n8n executions | executions | | | | |
| Model calls | calls | | | | |
| Input tokens | tokens | | | | |
| Output tokens | tokens | | | | |
| External API requests | requests | | | | |
| Database writes | writes | | | | |
| Binary data | MB | | | | |
| Human review | minutes | | | | |
| Retry attempts | attempts | | | | |

Record fan-out and nested retry assumptions. The maximum should describe a real bounded path, not an arbitrary worst case with impossible combinations.

## 3. Cost inputs

| Cost component | Rate / allocation | Basis | Source | Measured, allocated, or estimated? |
|---|---:|---|---|---|
| Model input | | Per million tokens or provider unit | | |
| Model output | | Per million tokens or provider unit | | |
| External APIs | | Per request / record / operation | | |
| n8n platform | | Allocated monthly share | | |
| Hosting / compute | | Allocated monthly share | | |
| Database / storage | | Allocated monthly share | | |
| Data transfer | | Provider billing unit | | |
| Human review | | Cost per hour | | |
| Incident handling | | Expected hours per period | | |

Use current primary pricing documentation. Include cached tokens, reasoning tokens, batch pricing, minimum charges, currency conversion, taxes, and regional differences where relevant. Do not mix a public list price with a negotiated client rate without labeling the difference.

## 4. Calculation

**Monthly variable cost**

`sum(resource quantity × applicable unit rate)`

**Monthly allocated fixed cost**

`sum(allocated platform, hosting, database, and storage cost)`

**Monthly human and exception cost**

`review hours × loaded hourly rate + incident hours × loaded hourly rate`

**Total monthly operating cost**

`variable cost + allocated fixed cost + human and exception cost`

**Cost per successful business outcome**

`total monthly operating cost ÷ confirmed successful outcomes`

Do not divide by incoming events if many are rejected, duplicated, or left unresolved. Track those outcomes separately so a low unit cost cannot hide a high failure rate.

## 5. Scenario analysis

| Scenario | Volume | Calls per item | Retry ceiling | Human review rate | Estimated total cost | Capacity concern |
|---|---:|---:|---:|---:|---:|---|
| Expected | | | | | | |
| Peak | | | | | | |
| Dependency degradation | | | | | | |
| Input-volume anomaly | | | | | | |
| Model/prompt regression | | | | | | |

For each scenario, record the assumptions that change. Do not assume every retry repeats every step; map the actual execution path.

## 6. Operating limits and response

- Maximum accepted input per trigger:
- Maximum batch size:
- Maximum model calls per operation:
- Maximum input/output tokens:
- Maximum tool calls:
- Maximum attempts per dependency:
- Maximum elapsed time:
- Maximum concurrent operations:
- Monthly budget threshold:
- Per-operation cost threshold:
- Owner of the threshold:
- Action at warning threshold:
- Action at hard limit:
- Safe behavior if processing is paused:

A hard limit must not silently discard business work. Define whether excess work is rejected, deferred, queued, or routed to manual review.

## 7. Measurement and review

- Measurement source:
- Dashboard / query:
- Review cadence:
- Baseline period:
- Actual cost per successful outcome:
- Difference from estimate:
- Main variance drivers:
- Corrective action:
- Owner and due date:

Recalculate after material changes to model, prompt, context, tool list, provider plan, workflow volume, retry policy, or retention configuration.

## 8. Approval

- Business owner:
- Technical owner:
- Budget approver:
- Accepted monthly range:
- Accepted per-outcome range:
- Residual risks:
- Approval date:
