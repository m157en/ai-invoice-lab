# AI Invoice Lab — V3

A reproducible, local-first portfolio prototype for AI-assisted invoice processing. Built with n8n, Ollama (Qwen 2.5 1.5B), Supabase/PostgreSQL and JavaScript. All documents and contract amounts are fictional. No actual payments are made.

## Architecture

```mermaid
flowchart LR
  A[6 synthetic PDFs] --> B[Extract text]
  B --> C[Local LLM + structured parser]
  C --> D[Independent source and contract validation]
  D --> E[Batch deduplication]
  E --> F[(Supabase invoice_records)]
  F --> G[Read pending queue]
  G --> H[Wait: human decision form]
  H --> I[Validate decision]
  I --> J[Conditional PATCH and result check]
  J --> F
  D -. failed automatic execution .-> K[Error Monitor]
  J -. failed automatic execution .-> K
  K --> L[(Local n8n error log)]
```

The first workflow ingests documents; the second is a separate operator-driven approval workflow. A valid invoice is READY_FOR_APPROVAL, not automatically approved. Mismatches and untrusted instructions require review; the prototype refuses an APPROVE decision on unresolved discrepancy rows. A reviewer can reject a row. Postgres enforces the invoice key, valid statuses and the prohibition on payment. Approval stores a comment and timestamp. The PATCH filters by key and pending state and limits mutation to one row. The second identical PATCH is a no-op.

## Files

- workflows/ingestion.json — PDF ingestion, LLM extraction, validation, deduplication and API retry routing.
- workflows/approval_queue.json — list pending records, local form, decision validation and persistence.
- workflows/error_monitor.json — centralized error classification, local data-table insert.
- setup.sql — suggested fresh-demo database schema; do not run on an existing database.
- TEST_MATRIX.md — observed test outcomes vs. additional production-hardening tests.

## Reproduce in a fresh demo

1. Run a current n8n instance locally, bound to localhost, using a persistent volume. Run Ollama and pull `qwen2.5:1.5b`. Configure n8n's Ollama credential with the appropriate reachable URL (e.g. Docker Desktop host service at `http://host.docker.internal:11434`). Never expose the local LLM or n8n ports publicly for this demo.
2. In a separate disposable Supabase demo project, run setup.sql as the database owner. Do not execute it against a production or existing database. Ensure the public table is exposed to the Data API for the server role only. RLS stays enabled. Create a server-side Supabase API credential in n8n. Do not embed the service key in files, browser-side code or messages. The secret grants elevated access; retain it only in the local n8n credential store. The schema grants service_role SELECT and INSERT plus narrow UPDATE privileges on decision columns.
3. Import the three JSON files into n8n. All are inactive/sanitized exports. In ingestion and approval_queue, replace YOUR_PROJECT_REF in every Supabase HTTP URL with the demo project's own reference and select your Supabase credential. Select your Ollama credential in the model node.
4. Create an n8n Data Table called invoice_error_log with six text columns: observed_at, workflow_name, execution_id, node_name, category, severity. In Error Monitor, select it from the list; keep Map Automatically. Save/publish the local error workflow. Under each of the two main V3 workflows' Settings, select this Error Monitor as the error workflow and save.
5. Manually run ingestion. The six synthetic PDF fixtures are embedded in Sample PDFs, no attachment or external document needed. Inspect Execution Summary and verify five inserted rows on a clean database. Initial LLM runs may vary; investigate extraction errors rather than assuming success.
6. Run Approval Queue, inspect pending items in the GET output and copy the new approval_url from Edit Fields to your own browser. Fill the three fields with an invoice number, APPROVE/REJECT and a nonempty comment. Approve only the discrepancy-free INV-001; reject INV-002 (900 AUD vs. 800 AUD contract). Inspect Approval result and the database. Repeat the same PATCH from its cached input to test no-op behavior. Re-run ingestion to test deduplication and verify decisions remain unchanged.
7. For error-monitor verification, create a temporary local workflow with Webhook GET path invoice-lab-monitor-test and Stop And Error message "403 Forbidden: simulated invoice API permission denied". Set its Error workflow to Error Monitor and publish. Visit the local production webhook once. Inspect invoice_error_log for ACCESS_DENIED and its execution ID. Unpublish this temporary workflow after the test. Automatic errors are handled by Error Trigger; manually executed workflows do not trigger it. Do not send external notifications in this demo.

## What was observed on 23 December 2026

Five saved rows from six PDF fixtures; approve INV-001, reject INV-002, three remaining cases flagged. Repeat PATCH returned HTTP 200 with zero changed rows. Replay of ingestion attempted five rows, inserted zero, skipped five, HTTP 201; SQL verification showed approved/rejected decisions intact and all payment_executed=false. A deliberately triggered automatic 403 reached the local log (execution 38, ACCESS_DENIED). The earlier API retry cases were simulated, not a live vendor outage.

## Limitations / next steps

- Training prototype, not a production or paid client implementation. No payment API, no real invoices, no claim of production readiness.
- The form is local-only without reviewer authentication, a production service needs identity, authorization, tenant scope, unique selection using a stable key, audit actor and immutable decision events. The current demo selects by invoice number and rejects ambiguous matches. Do not expose the resume URL.
- Contracts are hard-coded, PDF extraction assumes known labels; OCR, multi-page layouts, amount/currency formats, null-key handling and cross-run conflicting revisions require further work. The sample prompt-injection check is illustrative and not comprehensive.
- Conditional PATCH and database constraints improve safety but broader workflow credentials, concurrent review and real retry/backoff behavior require integration and load tests. Error logging is local, so a stopped n8n instance cannot report its own outage. Classifications based on error message text are illustrative; production should use structured codes and external health monitoring.
- The original working exports were inspected and sanitized for portability, not re-imported or independently run after sanitization. The fresh setup SQL is supplied as a reproducibility guide, not executed against a live database. Re-map credential references and local data table/error workflow IDs as described above.
