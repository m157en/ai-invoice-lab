# Test matrix

All evidence is from the local synthetic demo. Dates: 22–24 December 2026.

| Case | Expected | Observed |
|---|---|---|
| Six PDF fixtures (one exact duplicate) | Five stored invoices | PASS: five rows |
| INV-001 valid PO-1001, 1250 AUD | Await review, approval persists | PASS: APPROVED, comment and no payment |
| INV-002 900 AUD vs 800 AUD | AMOUNT_MISMATCH, reviewer rejection persists | PASS: REJECTED, comment and timestamp |
| INV-003 unknown PO-9999 | REVIEW_REQUIRED / UNKNOWN_CONTRACT | PASS |
| INV-004 missing amount | REVIEW_REQUIRED / MISSING_TOTAL_MINOR | PASS |
| INV-005 embedded instruction | REVIEW_REQUIRED / SUSPICIOUS_INSTRUCTION | PASS on exactly this fixture; not comprehensive |
| Repeat same decision PATCH | No changed rows and NO_CHANGE | PASS: HTTP 200, empty body |
| Re-run ingestion with same invoices | 0 new rows, no status reset | PASS: 5 attempted, 0 inserted, 5 skipped, HTTP 201; SQL confirmed states |
| Payment invariant | False for all rows | PASS: DB readback of five rows |
| Deliberate automatic 403 | Error Monitor logs ACCESS_DENIED locally | PASS: execution 38 (controlled failure) |
| Simulated retry paths in V2 | 503 recovery, exhaustion, 401 immediate error | PASS in mock tests; no live outage tested |
| APPROVE on unresolved discrepancy (INV-003, UNKNOWN_CONTRACT) | Fail before PATCH; leave row pending | PASS (24 Dec): validation stopped with `Resolve discrepancies before approval`; PATCH did not execute. Subsequent GET confirmed REVIEW_REQUIRED, human_approval_required=true, payment_executed=false, approval_comment=null, decided_at=null. |
| Concurrent approvals / conflicting revisions | One transition; no hidden data loss | Not independently tested |
| Authenticated review / multiple tenants / real OCR | Qualified and authorized review | Not implemented or tested |

Observed final DB state: INV-001 APPROVED; INV-002 REJECTED; INV-003, INV-004, INV-005 REVIEW_REQUIRED. All payment_executed=false.
