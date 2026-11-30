-- 027_statement_email_delivery_hardening.sql
-- Phase 5.4: Secure Email Delivery Hardening.
-- Adds idempotency_key, server-side rate limiting (60s cooldown per user+statement),
-- and verified-account-email recipient enforcement for EMAIL deliveries.

ALTER TABLE public.statement_deliveries
  ADD COLUMN IF NOT EXISTS idempotency_key text NULL CHECK (
    idempotency_key IS NULL
    OR (char_length(trim(idempotency_key)) >= 8 AND char_length(idempotency_key) <= 128)
  );

CREATE UNIQUE INDEX IF NOT EXISTS uq_statement_deliveries_idempotency
  ON public.statement_deliveries(flat_id, member_id, idempotency_key)
  WHERE idempotency_key IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_statement_deliveries_rate_limit
  ON public.statement_deliveries(statement_id, member_id, channel, attempted_at DESC);

-- Extend immutability trigger function to also protect idempotency_key.
CREATE OR REPLACE FUNCTION public.enforce_statement_delivery_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Statement delivery history is append-only; DELETE is forbidden'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.statement_id IS DISTINCT FROM OLD.statement_id
     OR NEW.flat_id IS DISTINCT FROM OLD.flat_id
     OR NEW.member_id IS DISTINCT FROM OLD.member_id
     OR NEW.channel IS DISTINCT FROM OLD.channel
     OR NEW.recipient IS DISTINCT FROM OLD.recipient
     OR NEW.subject IS DISTINCT FROM OLD.subject
     OR NEW.idempotency_key IS DISTINCT FROM OLD.idempotency_key
     OR NEW.attempted_at IS DISTINCT FROM OLD.attempted_at
     OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'Historical delivery identity fields are immutable'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status IN ('SENT', 'FAILED') THEN
    RAISE EXCEPTION 'Terminal delivery status (%) cannot be modified; create a new attempt to retry', OLD.status
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status = 'SHARED' AND NEW.status <> 'FAILED' THEN
    RAISE EXCEPTION 'Invalid delivery transition from SHARED to %', NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  IF OLD.status = 'PREPARED' AND NEW.status NOT IN ('SHARED', 'SENT', 'FAILED') THEN
    RAISE EXCEPTION 'Invalid delivery transition from PREPARED to %', NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  RETURN NEW;
END;
$$;

-- Hardened EMAIL delivery attempt RPC:
-- 1. Requires authenticated user + active flat membership + FINALIZED statement.
-- 2. Restricts recipient to the authenticated user's own verified email.
-- 3. Enforces idempotency_key uniqueness for non-failed attempts.
-- 4. Enforces 60-second per-user/per-statement cooldown for PREPARED/SENT attempts.
CREATE OR REPLACE FUNCTION public.create_statement_email_delivery_attempt(
  p_statement_id uuid,
  p_recipient text,
  p_subject text,
  p_idempotency_key text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_stmt public.monthly_statements;
  v_flat_status public.flat_status;
  v_member public.flat_members;
  v_auth_email text;
  v_email_confirmed_at timestamptz;
  v_clean_recipient text;
  v_clean_subject text;
  v_clean_key text;
  v_existing public.statement_deliveries;
  v_recent_count integer;
  v_delivery public.statement_deliveries;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_stmt
  FROM public.monthly_statements ms
  WHERE ms.id = p_statement_id;

  IF v_stmt.id IS NULL THEN
    RAISE EXCEPTION 'Monthly statement not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = v_stmt.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot record email delivery for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_stmt.status <> 'FINALIZED' THEN
    RAISE EXCEPTION 'Only FINALIZED statements can be emailed (got %)', v_stmt.status
      USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_member
  FROM public.flat_members fm
  WHERE fm.flat_id = v_stmt.flat_id
    AND fm.user_id = v_uid
    AND fm.status = 'ACTIVE';

  IF v_member.id IS NULL THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  SELECT u.email, u.email_confirmed_at
  INTO v_auth_email, v_email_confirmed_at
  FROM auth.users u
  WHERE u.id = v_uid;

  IF v_auth_email IS NULL OR v_email_confirmed_at IS NULL THEN
    RAISE EXCEPTION 'Authenticated user must have a verified email address'
      USING ERRCODE = '42501';
  END IF;

  v_clean_recipient := lower(NULLIF(trim(p_recipient), ''));
  IF v_clean_recipient IS NULL OR v_clean_recipient <> lower(trim(v_auth_email)) THEN
    RAISE EXCEPTION 'RECIPIENT_NOT_AUTHORIZED: Statement email can only be sent to your verified account email'
      USING ERRCODE = '42501';
  END IF;

  v_clean_key := NULLIF(trim(p_idempotency_key), '');
  IF v_clean_key IS NOT NULL THEN
    SELECT * INTO v_existing
    FROM public.statement_deliveries sd
    WHERE sd.flat_id = v_stmt.flat_id
      AND sd.member_id = v_member.id
      AND sd.idempotency_key = v_clean_key;

    IF v_existing.id IS NOT NULL THEN
      IF v_existing.status = 'SENT' THEN
        RAISE EXCEPTION 'EMAIL_DUPLICATE_REQUEST: Statement email already sent for this request'
          USING ERRCODE = 'P0001';
      END IF;
      RETURN v_existing.id;
    END IF;
  END IF;

  -- Server-side rate limit: max 1 non-failed EMAIL attempt per user + statement per 60s
  SELECT COUNT(*) INTO v_recent_count
  FROM public.statement_deliveries sd
  WHERE sd.statement_id = v_stmt.id
    AND sd.member_id = v_member.id
    AND sd.channel = 'EMAIL'
    AND sd.status IN ('PREPARED', 'SENT')
    AND sd.attempted_at >= now() - interval '60 seconds';

  IF v_recent_count > 0 THEN
    RAISE EXCEPTION 'EMAIL_RATE_LIMITED: Please wait 60 seconds before sending another statement email'
      USING ERRCODE = 'P0001';
  END IF;

  v_clean_subject := NULLIF(trim(p_subject), '');

  INSERT INTO public.statement_deliveries (
    statement_id,
    flat_id,
    member_id,
    channel,
    status,
    recipient,
    subject,
    idempotency_key
  )
  VALUES (
    v_stmt.id,
    v_stmt.flat_id,
    v_member.id,
    'EMAIL',
    'PREPARED',
    v_clean_recipient,
    v_clean_subject,
    v_clean_key
  )
  RETURNING * INTO v_delivery;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    v_stmt.flat_id,
    v_uid,
    'STATEMENT_DELIVERY_ATTEMPTED',
    'statement_delivery',
    v_delivery.id,
    jsonb_build_object(
      'statement_id', v_stmt.id,
      'delivery_id', v_delivery.id,
      'channel', v_delivery.channel,
      'status', v_delivery.status
    )
  );

  RETURN v_delivery.id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_statement_email_delivery_attempt(
  uuid, text, text, text
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_statement_email_delivery_attempt(
  uuid, text, text, text
) TO authenticated;
