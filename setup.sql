-- Fresh disposable demo project only. This is a standalone schema template.
BEGIN;
CREATE TABLE public.invoice_records (
  invoice_key text PRIMARY KEY,
  source_id text NOT NULL,
  invoice jsonb NOT NULL,
  extraction_mode text NOT NULL,
  status text NOT NULL,
  reasons jsonb NOT NULL DEFAULT '[]'::jsonb,
  human_approval_required boolean NOT NULL DEFAULT true,
  payment_executed boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  approval_comment text,
  decided_at timestamptz,
  CONSTRAINT invoice_records_payment_executed_check CHECK (NOT payment_executed),
  CONSTRAINT invoice_records_status_check CHECK (status IN
    ('READY_FOR_APPROVAL','REVIEW_REQUIRED','APPROVED','REJECTED')),
  CONSTRAINT invoice_records_human_approval_required_check CHECK (
    (status IN ('READY_FOR_APPROVAL','REVIEW_REQUIRED') AND human_approval_required IS TRUE)
    OR
    (status IN ('APPROVED','REJECTED') AND human_approval_required IS FALSE
     AND decided_at IS NOT NULL AND nullif(btrim(approval_comment),'') IS NOT NULL)
  )
);
ALTER TABLE public.invoice_records ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.invoice_records FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT, INSERT ON TABLE public.invoice_records TO service_role;
GRANT UPDATE (status, human_approval_required, approval_comment, decided_at)
  ON TABLE public.invoice_records TO service_role;
COMMIT;
