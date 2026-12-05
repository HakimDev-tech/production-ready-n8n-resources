# Production-Ready n8n — Companion Resources

This directory is the staged, reader-facing companion package for *Production-Ready n8n: A Practical Reliability Playbook for Client Automations*. It is intended to become the root of a separate public repository.

## Contents

- `workflows/`: three inactive reference workflow exports, PostgreSQL schema, liveness query, and installation/acceptance guide
- `checklists/`: pre-production audit and client handover
- `templates/`: operational contract, test plan, error classification, incident, recovery, release, and cost worksheets

## Important verification status

These workflow exports are teaching and review fixtures, not production-ready drop-ins.

- Static JSON and connection-reference checks have been performed.
- Import into n8n, credential configuration, PostgreSQL execution, and live API runtime acceptance have **not** been completed for this release.
- Workflow 01 has a known unresolved runtime issue: an earlier local invalid-input request returned HTTP 200 with an empty body. Its source response path was revised, but readers must verify that invalid input returns the documented HTTP 400 status and response body on their own target instance before activation.
- Workflow 02 demonstrates a database-local effect. It does not make a remote API action atomic.
- Workflow 03 requires a source API that implements the documented stable-snapshot pagination contract. Its endpoint and initial cursor are placeholders; retry behavior is not rate-limit-aware; source deletions and tombstones are not processed.

## Reader-owned configuration and credentials

Every reader must configure their own n8n credentials, database roles, JWT verification settings, API access, and environment-specific values. No author credentials or reusable secrets are included. Never request, publish, or reuse another person's credentials.

Use a dedicated non-production n8n instance and dedicated PostgreSQL database. Do not apply the schema to n8n's internal database. Read `workflows/README.md` completely before importing any workflow.

## Suggested workflow

1. Read the compatibility target and prerequisites in `workflows/README.md`.
2. Review `workflows/sql/schema.sql` and provision least-privilege roles.
3. Import one workflow at a time into a disposable environment.
4. Configure credentials owned by your environment.
5. Execute every acceptance case and inspect both n8n execution data and PostgreSQL state.
6. Record exact versions, configuration, evidence, and unresolved limitations before any production decision.

## Scope and license

Public availability does not itself grant permission to redistribute, resell, sublicense, or incorporate these files into another product. The repository owner must attach an explicit license before publication if reuse rights are intended. Until then, all rights are reserved by the copyright holder, except rights that cannot legally be restricted.

## Related book

The book explains the engineering principles and the acceptance evidence expected before client deployment. These files supplement the book; they do not replace the reader's own security review, testing, or operational responsibility.
