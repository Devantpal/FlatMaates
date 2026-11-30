-- Phase 9.3 Security & Aggregation Test for get_flat_dashboard_summary(uuid)
BEGIN;

SET LOCAL ROLE postgres;

-- Create two isolated test users and two flats
INSERT INTO auth.users (id, email)
VALUES
  ('93000000-0000-0000-0000-000000000001', 'dash.a@flatmaates.test'),
  ('93000000-0000-0000-0000-000000000002', 'dash.b@flatmaates.test')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('93100000-0000-0000-0000-000000000001', 'Dash Flat A', '93000000-0000-0000-0000-000000000001'),
  ('93100000-0000-0000-0000-000000000002', 'Dash Flat B', '93000000-0000-0000-0000-000000000002');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('93200000-0000-0000-0000-000000000001', '93100000-0000-0000-0000-000000000001', '93000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('93200000-0000-0000-0000-000000000002', '93100000-0000-0000-0000-000000000002', '93000000-0000-0000-0000-000000000002', 'OWNER', 'ACTIVE', NULL),
  ('93200000-0000-0000-0000-000000000003', '93100000-0000-0000-0000-000000000001', '93000000-0000-0000-0000-000000000002', 'MEMBER', 'LEFT', now());

-- 1. Unauthenticated call must fail
DO $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', '', true);
  BEGIN
    PERFORM public.get_flat_dashboard_summary('93100000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'Expected authentication failure for unauthenticated caller';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    NULL;
  END;
END $$;

-- 2. Cross-tenant / LEFT member call must fail
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '93000000-0000-0000-0000-000000000002', true);

DO $$
BEGIN
  BEGIN
    PERFORM public.get_flat_dashboard_summary('93100000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'Expected access denied for LEFT/non-active member';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    NULL;
  END;
END $$;

-- 3. Active member succeeds and gets deterministic summary
SELECT set_config('request.jwt.claim.sub', '93000000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_res jsonb;
BEGIN
  v_res := public.get_flat_dashboard_summary('93100000-0000-0000-0000-000000000001');
  IF (v_res->'flat'->>'name') <> 'Dash Flat A' THEN
    RAISE EXCEPTION 'Unexpected flat name: %', v_res;
  END IF;
  IF (v_res->'members'->>'active_count')::int <> 1 THEN
    RAISE EXCEPTION 'Expected active_count=1, got %', v_res->'members';
  END IF;
  IF (v_res->'members'->>'total_count')::int <> 2 THEN
    RAISE EXCEPTION 'Expected total_count=2, got %', v_res->'members';
  END IF;
END $$;

ROLLBACK;
