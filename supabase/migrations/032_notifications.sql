-- 032_notifications.sql
-- Phase 8: Notifications & Automation Foundation.
-- Informational event notifications derived from authoritative backend financial
-- operations. Never mutates or replaces shared or personal accounting state.

CREATE TYPE public.notification_event_type AS ENUM (
  'EXPENSE_CREATED',
  'EXPENSE_APPROVAL_REQUIRED',
  'EXPENSE_APPROVED',
  'EXPENSE_REJECTED',
  'SETTLEMENT_CREATED',
  'SETTLEMENT_UPDATED',
  'SETTLEMENT_COMPLETED',
  'PERSONAL_TRANSACTION_CREATED',
  'PERSONAL_REPAYMENT_CREATED',
  'PERSONAL_REPAYMENT_CANCELLED',
  'PERSONAL_OUTSTANDING_CHANGED',
  'STATEMENT_GENERATED',
  'STATEMENT_FINALIZED',
  'STATEMENT_READY_TO_SHARE',
  'STATEMENT_EMAIL_SENT',
  'STATEMENT_EMAIL_FAILED'
);

CREATE TYPE public.notification_status AS ENUM (
  'UNREAD',
  'READ'
);

CREATE TABLE public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  flat_id uuid NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  event_type public.notification_event_type NOT NULL,
  title text NOT NULL CHECK (char_length(trim(title)) BETWEEN 1 AND 160),
  body text NOT NULL CHECK (char_length(trim(body)) BETWEEN 1 AND 400),
  entity_type text NOT NULL CHECK (char_length(trim(entity_type)) BETWEEN 1 AND 64),
  entity_id uuid NOT NULL,
  status public.notification_status NOT NULL DEFAULT 'UNREAD',
  read_at timestamptz NULL,
  dedup_key text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_notifications_dedup_key UNIQUE (dedup_key),
  CONSTRAINT chk_notifications_read_consistency CHECK (
    (status = 'UNREAD' AND read_at IS NULL)
    OR (status = 'READ' AND read_at IS NOT NULL)
  )
);

CREATE INDEX idx_notifications_user_status_created
  ON public.notifications(user_id, status, created_at DESC);

CREATE INDEX idx_notifications_user_created
  ON public.notifications(user_id, created_at DESC);

CREATE INDEX idx_notifications_flat_created
  ON public.notifications(flat_id, created_at DESC);

CREATE TRIGGER trg_notifications_updated_at
  BEFORE UPDATE ON public.notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.notification_preferences (
  user_id uuid PRIMARY KEY REFERENCES public.users(id) ON DELETE RESTRICT,
  expense_notifications boolean NOT NULL DEFAULT true,
  settlement_notifications boolean NOT NULL DEFAULT true,
  personal_transaction_notifications boolean NOT NULL DEFAULT true,
  personal_repayment_notifications boolean NOT NULL DEFAULT true,
  statement_notifications boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_notification_preferences_updated_at
  BEFORE UPDATE ON public.notification_preferences
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- IMMUTABILITY TRIGGER (IDENTITY IMMUTABLE, NO HARD DELETE)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.enforce_notification_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Notifications are retained history; DELETE is forbidden'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.user_id IS DISTINCT FROM OLD.user_id
     OR NEW.flat_id IS DISTINCT FROM OLD.flat_id
     OR NEW.event_type IS DISTINCT FROM OLD.event_type
     OR NEW.title IS DISTINCT FROM OLD.title
     OR NEW.body IS DISTINCT FROM OLD.body
     OR NEW.entity_type IS DISTINCT FROM OLD.entity_type
     OR NEW.entity_id IS DISTINCT FROM OLD.entity_id
     OR NEW.dedup_key IS DISTINCT FROM OLD.dedup_key
     OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'Notification identity fields are immutable'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status = 'READ' AND NEW.status = 'UNREAD' THEN
    RAISE EXCEPTION 'READ notification cannot revert to UNREAD'
      USING ERRCODE = 'P0001';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notifications_immutable
  BEFORE UPDATE OR DELETE ON public.notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_notification_immutability();

-- ============================================================================
-- GRANTS & STRICT USER-SCOPED RLS
-- ============================================================================

REVOKE ALL ON public.notifications FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.notifications TO authenticated;

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY notifications_select_own
  ON public.notifications
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

REVOKE ALL ON public.notification_preferences FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.notification_preferences TO authenticated;

ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY notification_preferences_select_own
  ON public.notification_preferences
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- ============================================================================
-- SERVER-ONLY NOTIFICATION EMISSION HELPER (IDEMPOTENT / DEDUPLICATED)
-- ============================================================================

CREATE OR REPLACE FUNCTION public._emit_notification(
  p_user_id uuid,
  p_flat_id uuid,
  p_event_type public.notification_event_type,
  p_title text,
  p_body text,
  p_entity_type text,
  p_entity_id uuid
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_prefs public.notification_preferences;
  v_enabled boolean := true;
  v_dedup_key text;
  v_id uuid;
BEGIN
  IF p_user_id IS NULL OR p_entity_id IS NULL THEN
    RETURN NULL;
  END IF;

  SELECT * INTO v_prefs
  FROM public.notification_preferences np
  WHERE np.user_id = p_user_id;

  IF v_prefs.user_id IS NOT NULL THEN
    v_enabled := CASE
      WHEN p_event_type IN (
        'EXPENSE_CREATED',
        'EXPENSE_APPROVAL_REQUIRED',
        'EXPENSE_APPROVED',
        'EXPENSE_REJECTED'
      ) THEN v_prefs.expense_notifications
      WHEN p_event_type IN (
        'SETTLEMENT_CREATED',
        'SETTLEMENT_UPDATED',
        'SETTLEMENT_COMPLETED'
      ) THEN v_prefs.settlement_notifications
      WHEN p_event_type = 'PERSONAL_TRANSACTION_CREATED'
        THEN v_prefs.personal_transaction_notifications
      WHEN p_event_type IN (
        'PERSONAL_REPAYMENT_CREATED',
        'PERSONAL_REPAYMENT_CANCELLED',
        'PERSONAL_OUTSTANDING_CHANGED'
      ) THEN v_prefs.personal_repayment_notifications
      WHEN p_event_type IN (
        'STATEMENT_GENERATED',
        'STATEMENT_FINALIZED',
        'STATEMENT_READY_TO_SHARE',
        'STATEMENT_EMAIL_SENT',
        'STATEMENT_EMAIL_FAILED'
      ) THEN v_prefs.statement_notifications
      ELSE true
    END;
  END IF;

  IF NOT v_enabled THEN
    RETURN NULL;
  END IF;

  v_dedup_key := p_event_type::text || ':' || p_entity_id::text || ':' || p_user_id::text;

  INSERT INTO public.notifications (
    user_id,
    flat_id,
    event_type,
    title,
    body,
    entity_type,
    entity_id,
    status,
    dedup_key
  )
  VALUES (
    p_user_id,
    p_flat_id,
    p_event_type,
    trim(p_title),
    trim(p_body),
    trim(p_entity_type),
    p_entity_id,
    'UNREAD',
    v_dedup_key
  )
  ON CONFLICT (dedup_key) DO NOTHING
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

REVOKE ALL ON FUNCTION public._emit_notification(
  uuid, uuid, public.notification_event_type, text, text, text, uuid
) FROM PUBLIC, anon, authenticated;

-- ============================================================================
-- AUTHORITATIVE CLIENT RPCS: READ STATE & PREFERENCES
-- ============================================================================

CREATE OR REPLACE FUNCTION public.mark_notification_read(
  p_notification_id uuid
)
RETURNS public.notifications
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_notif public.notifications;
  v_updated public.notifications;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_notif
  FROM public.notifications n
  WHERE n.id = p_notification_id
  FOR UPDATE;

  IF v_notif.id IS NULL THEN
    RAISE EXCEPTION 'Notification not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_notif.user_id <> v_uid THEN
    RAISE EXCEPTION 'Cannot modify another user notification' USING ERRCODE = '42501';
  END IF;

  IF v_notif.status = 'READ' THEN
    RETURN v_notif;
  END IF;

  UPDATE public.notifications
  SET status = 'READ',
      read_at = now()
  WHERE id = v_notif.id
  RETURNING * INTO v_updated;

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_notification_read(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_notification_read(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.mark_all_notifications_read()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_count integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  UPDATE public.notifications
  SET status = 'READ',
      read_at = now()
  WHERE user_id = v_uid
    AND status = 'UNREAD';

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_all_notifications_read() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_all_notifications_read() TO authenticated;

CREATE OR REPLACE FUNCTION public.upsert_notification_preferences(
  p_expense_notifications boolean,
  p_settlement_notifications boolean,
  p_personal_transaction_notifications boolean,
  p_personal_repayment_notifications boolean,
  p_statement_notifications boolean
)
RETURNS public.notification_preferences
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_row public.notification_preferences;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.notification_preferences (
    user_id,
    expense_notifications,
    settlement_notifications,
    personal_transaction_notifications,
    personal_repayment_notifications,
    statement_notifications
  )
  VALUES (
    v_uid,
    COALESCE(p_expense_notifications, true),
    COALESCE(p_settlement_notifications, true),
    COALESCE(p_personal_transaction_notifications, true),
    COALESCE(p_personal_repayment_notifications, true),
    COALESCE(p_statement_notifications, true)
  )
  ON CONFLICT (user_id) DO UPDATE
  SET expense_notifications = EXCLUDED.expense_notifications,
      settlement_notifications = EXCLUDED.settlement_notifications,
      personal_transaction_notifications = EXCLUDED.personal_transaction_notifications,
      personal_repayment_notifications = EXCLUDED.personal_repayment_notifications,
      statement_notifications = EXCLUDED.statement_notifications
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

REVOKE ALL ON FUNCTION public.upsert_notification_preferences(
  boolean, boolean, boolean, boolean, boolean
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_notification_preferences(
  boolean, boolean, boolean, boolean, boolean
) TO authenticated;

-- ============================================================================
-- AUTHORITATIVE BACKEND EVENT TRIGGERS (FAIL-SAFE: NEVER ROLL BACK FINANCIAL TX)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.notify_on_personal_transaction()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_to_user uuid;
  v_from_user uuid;
  v_amount_inr text;
BEGIN
  v_amount_inr := '₹' || trim(to_char(NEW.amount_paise / 100.0, 'FM999999999990.00'));

  SELECT fm.user_id INTO v_to_user FROM public.flat_members fm WHERE fm.id = NEW.to_member_id;
  SELECT fm.user_id INTO v_from_user FROM public.flat_members fm WHERE fm.id = NEW.from_member_id;

  IF v_to_user IS NOT NULL AND v_to_user <> NEW.created_by THEN
    PERFORM public._emit_notification(
      v_to_user,
      NEW.flat_id,
      'PERSONAL_TRANSACTION_CREATED',
      'New personal transaction',
      v_amount_inr || ' recorded in your personal ledger.',
      'personal_transaction',
      NEW.id
    );
  END IF;

  IF v_from_user IS NOT NULL AND v_from_user <> NEW.created_by THEN
    PERFORM public._emit_notification(
      v_from_user,
      NEW.flat_id,
      'PERSONAL_TRANSACTION_CREATED',
      'New personal transaction',
      v_amount_inr || ' recorded in your personal ledger.',
      'personal_transaction',
      NEW.id
    );
  END IF;

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notify_personal_transactions
  AFTER INSERT ON public.personal_transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_on_personal_transaction();

CREATE OR REPLACE FUNCTION public.notify_on_personal_repayment()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_to_user uuid;
  v_from_user uuid;
  v_amount_inr text;
BEGIN
  v_amount_inr := '₹' || trim(to_char(NEW.amount_paise / 100.0, 'FM999999999990.00'));
  SELECT fm.user_id INTO v_to_user FROM public.flat_members fm WHERE fm.id = NEW.to_member_id;
  SELECT fm.user_id INTO v_from_user FROM public.flat_members fm WHERE fm.id = NEW.from_member_id;

  IF TG_OP = 'INSERT' THEN
    IF v_to_user IS NOT NULL AND v_to_user <> NEW.created_by THEN
      PERFORM public._emit_notification(
        v_to_user,
        NEW.flat_id,
        'PERSONAL_REPAYMENT_CREATED',
        'Personal repayment recorded',
        v_amount_inr || ' repayment recorded.',
        'personal_repayment',
        NEW.id
      );
    END IF;
    IF v_from_user IS NOT NULL AND v_from_user <> NEW.created_by THEN
      PERFORM public._emit_notification(
        v_from_user,
        NEW.flat_id,
        'PERSONAL_REPAYMENT_CREATED',
        'Personal repayment recorded',
        v_amount_inr || ' repayment recorded.',
        'personal_repayment',
        NEW.id
      );
    END IF;
  ELSIF TG_OP = 'UPDATE' AND OLD.status <> 'CANCELLED' AND NEW.status = 'CANCELLED' THEN
    IF v_to_user IS NOT NULL THEN
      PERFORM public._emit_notification(
        v_to_user,
        NEW.flat_id,
        'PERSONAL_REPAYMENT_CANCELLED',
        'Personal repayment cancelled',
        v_amount_inr || ' repayment was cancelled.',
        'personal_repayment',
        NEW.id
      );
    END IF;
    IF v_from_user IS NOT NULL AND v_from_user IS DISTINCT FROM v_to_user THEN
      PERFORM public._emit_notification(
        v_from_user,
        NEW.flat_id,
        'PERSONAL_REPAYMENT_CANCELLED',
        'Personal repayment cancelled',
        v_amount_inr || ' repayment was cancelled.',
        'personal_repayment',
        NEW.id
      );
    END IF;
  END IF;

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notify_personal_repayments
  AFTER INSERT OR UPDATE OF status ON public.personal_repayments
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_on_personal_repayment();

CREATE OR REPLACE FUNCTION public.notify_on_settlement()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_to_user uuid;
  v_from_user uuid;
  v_amount_inr text;
BEGIN
  v_amount_inr := '₹' || trim(to_char(NEW.amount_paise / 100.0, 'FM999999999990.00'));
  SELECT fm.user_id INTO v_to_user FROM public.flat_members fm WHERE fm.id = NEW.to_member_id;
  SELECT fm.user_id INTO v_from_user FROM public.flat_members fm WHERE fm.id = NEW.from_member_id;

  IF TG_OP = 'INSERT' THEN
    IF v_to_user IS NOT NULL AND v_to_user <> NEW.created_by THEN
      PERFORM public._emit_notification(
        v_to_user,
        NEW.flat_id,
        'SETTLEMENT_CREATED',
        'Settlement initiated',
        v_amount_inr || ' settlement pending confirmation.',
        'settlement',
        NEW.id
      );
    END IF;
  ELSIF TG_OP = 'UPDATE' AND OLD.status <> 'COMPLETED' AND NEW.status = 'COMPLETED' THEN
    IF v_from_user IS NOT NULL THEN
      PERFORM public._emit_notification(
        v_from_user,
        NEW.flat_id,
        'SETTLEMENT_COMPLETED',
        'Settlement completed',
        v_amount_inr || ' settlement marked completed.',
        'settlement',
        NEW.id
      );
    END IF;
    IF v_to_user IS NOT NULL AND v_to_user IS DISTINCT FROM v_from_user THEN
      PERFORM public._emit_notification(
        v_to_user,
        NEW.flat_id,
        'SETTLEMENT_COMPLETED',
        'Settlement completed',
        v_amount_inr || ' settlement marked completed.',
        'settlement',
        NEW.id
      );
    END IF;
  END IF;

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notify_settlements
  AFTER INSERT OR UPDATE OF status ON public.settlements
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_on_settlement();

CREATE OR REPLACE FUNCTION public.notify_on_expense()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_member record;
  v_amount_inr text;
BEGIN
  v_amount_inr := '₹' || trim(to_char(NEW.amount_paise / 100.0, 'FM999999999990.00'));
  FOR v_member IN
    SELECT fm.user_id
    FROM public.flat_members fm
    WHERE fm.flat_id = NEW.flat_id
      AND fm.status = 'ACTIVE'
      AND fm.user_id <> NEW.created_by
  LOOP
    PERFORM public._emit_notification(
      v_member.user_id,
      NEW.flat_id,
      'EXPENSE_CREATED',
      'New shared expense',
      COALESCE(NEW.description, 'Shared expense') || ' (' || v_amount_inr || ')',
      'expense',
      NEW.id
    );
  END LOOP;

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notify_expenses
  AFTER INSERT ON public.expenses
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_on_expense();

CREATE OR REPLACE FUNCTION public.notify_on_monthly_statement()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_member record;
  v_event public.notification_event_type;
  v_title text;
  v_body text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_event := 'STATEMENT_GENERATED';
    v_title := 'Monthly statement generated';
    v_body := 'Draft statement for ' || NEW.billing_month || ' is ready for review.';
  ELSIF TG_OP = 'UPDATE' AND OLD.status <> 'FINALIZED' AND NEW.status = 'FINALIZED' THEN
    v_event := 'STATEMENT_FINALIZED';
    v_title := 'Monthly statement finalized';
    v_body := 'Statement for ' || NEW.billing_month || ' has been finalized.';
  ELSE
    RETURN NEW;
  END IF;

  FOR v_member IN
    SELECT fm.user_id
    FROM public.flat_members fm
    WHERE fm.flat_id = NEW.flat_id
      AND fm.status = 'ACTIVE'
  LOOP
    PERFORM public._emit_notification(
      v_member.user_id,
      NEW.flat_id,
      v_event,
      v_title,
      v_body,
      'monthly_statement',
      NEW.id
    );
  END LOOP;

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notify_monthly_statements
  AFTER INSERT OR UPDATE OF status ON public.monthly_statements
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_on_monthly_statement();
