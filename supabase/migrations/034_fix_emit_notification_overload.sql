-- 034_fix_emit_notification_overload.sql
-- Drop the legacy 7-parameter overload of public._emit_notification so all
-- 7-arg and 8-arg callers resolve unambiguously to the 8-parameter version
-- with `p_dedup_key text DEFAULT NULL`.

DROP FUNCTION IF EXISTS public._emit_notification(
  uuid,
  uuid,
  public.notification_event_type,
  text,
  text,
  text,
  uuid
);
