-- 026_statement_deliveries.sql
-- Phase 5.3: Statement Delivery & History.
-- Append-oriented operational metadata tracking delivery attempts for FINALIZED
-- monthly statements. Never mutates operational financial records or statement totals.

CREATE TYPE public.statement_delivery_channel AS ENUM (
  'SHARE',
  'EMAIL'
);

CREATE TYPE public.statement_delivery_status AS ENUM (
  'PREPARED',
  'SHARED',
  'SENT',
  'FAILED'
);

CREATE TABLE public.statement_deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  statement_id uuid NOT NULL REFERENCES public.monthly_statements(id) ON DELETE RESTRICT,
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  channel public.statement_delivery_channel NOT NULL,
  status public.statement_delivery_status NOT NULL DEFAULT 'PREPARED',
  recipient text NULL,
  subject text NULL CHECK (subject IS NULL OR char_length(subject) <= 200),
  external_reference text NULL CHECK (
    external_reference IS NULL OR char_length(external_reference) <= 200
  ),
  failure_code text NULL CHECK (
    failure_code IS NULL OR char_length(failure_code) <= 64
  ),
  failure_message text NULL CHECK (
    failure_message IS NULL
    OR (char_length(trim(failure_message)) >= 1 AND char_length(failure_message) <= 240)
  ),
  attempted_at timestamptz NOT NULL DEFAULT now(),
  delivered_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_statement_deliveries_recipient_by_channel CHECK (
    (channel = 'SHARE' AND recipient IS NULL)
    OR (
      channel = 'EMAIL'
      AND recipient IS NOT NULL
      AND char_length(trim(recipient)) >= 3
      AND char_length(recipient) <= 254
      AND position('@' IN recipient) > 1
    )
  ),
  CONSTRAINT chk_statement_deliveries_delivered_consistency CHECK (
    (status IN ('SHARED', 'SENT') AND delivered_at IS NOT NULL)
    OR (status IN ('PREPARED', 'FAILED') AND delivered_at IS NULL)
  ),
  CONSTRAINT chk_statement_deliveries_failure_consistency CHECK (
    (status = 'FAILED' AND failure_message IS NOT NULL)
    OR (status <> 'FAILED' AND failure_code IS NULL AND failure_message IS NULL)
  )
);

CREATE INDEX idx_statement_deliveries_stmt_attempted
  ON public.statement_deliveries(statement_id, attempted_at DESC);

CREATE INDEX idx_statement_deliveries_flat_member
  ON public.statement_deliveries(flat_id, member_id, attempted_at DESC);

CREATE TRIGGER trg_statement_deliveries_updated_at
  BEFORE UPDATE ON public.statement_deliveries
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- IMMUTABILITY & STATE TRANSITION TRIGGER
-- ============================================================================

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

CREATE TRIGGER trg_statement_deliveries_immutable
  BEFORE UPDATE OR DELETE ON public.statement_deliveries
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_statement_delivery_immutability();

-- ============================================================================
-- GRANTS & ROW LEVEL SECURITY
-- ============================================================================

REVOKE ALL ON public.statement_deliveries FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.statement_deliveries TO authenticated;

ALTER TABLE public.statement_deliveries ENABLE ROW LEVEL SECURITY;

CREATE POLICY statement_deliveries_select
  ON public.statement_deliveries
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.monthly_statements ms
      WHERE ms.id = statement_id
        AND ms.flat_id = statement_deliveries.flat_id
        AND ms.status = 'FINALIZED'
    )
    AND (
      public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
      OR EXISTS (
        SELECT 1
        FROM public.flat_members fm
        WHERE fm.id = member_id
          AND fm.flat_id = statement_deliveries.flat_id
          AND fm.user_id = auth.uid()
          AND fm.status = 'ACTIVE'
      )
    )
  );

-- ============================================================================
-- AUTHORITATIVE RPC: CREATE DELIVERY ATTEMPT
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_statement_delivery_attempt(
  p_statement_id uuid,
  p_channel public.statement_delivery_channel,
  p_recipient text DEFAULT NULL,
  p_subject text DEFAULT NULL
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
  v_clean_recipient text;
  v_clean_subject text;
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
    RAISE EXCEPTION 'Cannot record delivery for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_stmt.status <> 'FINALIZED' THEN
    RAISE EXCEPTION 'Only FINALIZED statements can be delivered (got %)', v_stmt.status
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

  IF p_channel = 'SHARE' THEN
    v_clean_recipient := NULL;
  ELSE
    v_clean_recipient := NULLIF(trim(p_recipient), '');
    IF v_clean_recipient IS NULL OR position('@' IN v_clean_recipient) <= 1 THEN
      RAISE EXCEPTION 'Valid recipient email is required for EMAIL channel'
        USING ERRCODE = '22023';
    END IF;
  END IF;

  v_clean_subject := NULLIF(trim(p_subject), '');

  INSERT INTO public.statement_deliveries (
    statement_id,
    flat_id,
    member_id,
    channel,
    status,
    recipient,
    subject
  )
  VALUES (
    v_stmt.id,
    v_stmt.flat_id,
    v_member.id,
    p_channel,
    'PREPARED',
    v_clean_recipient,
    v_clean_subject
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

REVOKE ALL ON FUNCTION public.create_statement_delivery_attempt(
  uuid, public.statement_delivery_channel, text, text
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_statement_delivery_attempt(
  uuid, public.statement_delivery_channel, text, text
) TO authenticated;

-- ============================================================================
-- AUTHORITATIVE RPCs: CONTROLLED DELIVERY STATUS TRANSITIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public._authorize_delivery_actor(
  p_delivery public.statement_deliveries,
  p_uid uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_is_owner_or_admin boolean;
  v_is_self boolean;
BEGIN
  IF p_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_is_owner_or_admin := public.has_flat_role(
    p_delivery.flat_id,
    p_uid,
    ARRAY['OWNER', 'ADMIN']::public.flat_role[]
  );

  SELECT EXISTS (
    SELECT 1
    FROM public.flat_members fm
    WHERE fm.id = p_delivery.member_id
      AND fm.flat_id = p_delivery.flat_id
      AND fm.user_id = p_uid
      AND fm.status = 'ACTIVE'
  ) INTO v_is_self;

  IF NOT (v_is_owner_or_admin OR v_is_self) THEN
    RAISE EXCEPTION 'Not authorized to update this delivery record'
      USING ERRCODE = '42501';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public._authorize_delivery_actor(
  public.statement_deliveries, uuid
) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.mark_statement_delivery_shared(
  p_delivery_id uuid
)
RETURNS public.statement_deliveries
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_del public.statement_deliveries;
  v_updated public.statement_deliveries;
BEGIN
  SELECT * INTO v_del
  FROM public.statement_deliveries sd
  WHERE sd.id = p_delivery_id
  FOR UPDATE;

  IF v_del.id IS NULL THEN
    RAISE EXCEPTION 'Statement delivery not found' USING ERRCODE = 'P0002';
  END IF;

  PERFORM public._authorize_delivery_actor(v_del, v_uid);

  IF v_del.channel <> 'SHARE' THEN
    RAISE EXCEPTION 'Only SHARE deliveries can be marked SHARED'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_del.status <> 'PREPARED' THEN
    RAISE EXCEPTION 'Cannot mark delivery SHARED from status %', v_del.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.statement_deliveries
  SET
    status = 'SHARED',
    delivered_at = now()
  WHERE id = v_del.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'STATEMENT_DELIVERY_SHARED',
    'statement_delivery',
    v_updated.id,
    jsonb_build_object('status', v_del.status),
    jsonb_build_object(
      'statement_id', v_updated.statement_id,
      'delivery_id', v_updated.id,
      'channel', v_updated.channel,
      'status', v_updated.status
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_statement_delivery_shared(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_statement_delivery_shared(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.mark_statement_delivery_sent(
  p_delivery_id uuid,
  p_external_reference text DEFAULT NULL
)
RETURNS public.statement_deliveries
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_del public.statement_deliveries;
  v_updated public.statement_deliveries;
BEGIN
  SELECT * INTO v_del
  FROM public.statement_deliveries sd
  WHERE sd.id = p_delivery_id
  FOR UPDATE;

  IF v_del.id IS NULL THEN
    RAISE EXCEPTION 'Statement delivery not found' USING ERRCODE = 'P0002';
  END IF;

  PERFORM public._authorize_delivery_actor(v_del, v_uid);

  IF v_del.channel <> 'EMAIL' THEN
    RAISE EXCEPTION 'Only EMAIL deliveries can be marked SENT'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_del.status <> 'PREPARED' THEN
    RAISE EXCEPTION 'Cannot mark delivery SENT from status %', v_del.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.statement_deliveries
  SET
    status = 'SENT',
    delivered_at = now(),
    external_reference = NULLIF(trim(p_external_reference), '')
  WHERE id = v_del.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'STATEMENT_DELIVERY_SENT',
    'statement_delivery',
    v_updated.id,
    jsonb_build_object('status', v_del.status),
    jsonb_build_object(
      'statement_id', v_updated.statement_id,
      'delivery_id', v_updated.id,
      'channel', v_updated.channel,
      'status', v_updated.status
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_statement_delivery_sent(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_statement_delivery_sent(uuid, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.mark_statement_delivery_failed(
  p_delivery_id uuid,
  p_failure_code text DEFAULT NULL,
  p_failure_message text DEFAULT 'Delivery failed'
)
RETURNS public.statement_deliveries
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_del public.statement_deliveries;
  v_updated public.statement_deliveries;
  v_msg text;
BEGIN
  SELECT * INTO v_del
  FROM public.statement_deliveries sd
  WHERE sd.id = p_delivery_id
  FOR UPDATE;

  IF v_del.id IS NULL THEN
    RAISE EXCEPTION 'Statement delivery not found' USING ERRCODE = 'P0002';
  END IF;

  PERFORM public._authorize_delivery_actor(v_del, v_uid);

  IF v_del.status NOT IN ('PREPARED', 'SHARED') THEN
    RAISE EXCEPTION 'Cannot mark delivery FAILED from terminal status %', v_del.status
      USING ERRCODE = 'P0001';
  END IF;

  v_msg := COALESCE(NULLIF(trim(p_failure_message), ''), 'Delivery failed');

  UPDATE public.statement_deliveries
  SET
    status = 'FAILED',
    delivered_at = NULL,
    failure_code = NULLIF(trim(p_failure_code), ''),
    failure_message = left(v_msg, 240)
  WHERE id = v_del.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'STATEMENT_DELIVERY_FAILED',
    'statement_delivery',
    v_updated.id,
    jsonb_build_object('status', v_del.status),
    jsonb_build_object(
      'statement_id', v_updated.statement_id,
      'delivery_id', v_updated.id,
      'channel', v_updated.channel,
      'status', v_updated.status,
      'failure_code', v_updated.failure_code
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_statement_delivery_failed(uuid, text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_statement_delivery_failed(uuid, text, text) TO authenticated;
