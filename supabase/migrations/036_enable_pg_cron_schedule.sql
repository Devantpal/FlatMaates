-- 036_enable_pg_cron_schedule.sql
-- Phase 8.3.1: Enable pg_cron on hosted Supabase and register the single
-- daily UTC schedule (00:05 UTC) for public.run_scheduled_automation().

CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;

DO $$
DECLARE
  v_existing_job_id bigint;
BEGIN
  SELECT jobid INTO v_existing_job_id
  FROM cron.job
  WHERE jobname = 'flatmaates-daily-scheduled-automation';

  IF v_existing_job_id IS NOT NULL THEN
    PERFORM cron.unschedule(v_existing_job_id);
  END IF;
END $$;

SELECT cron.schedule(
  'flatmaates-daily-scheduled-automation',
  '5 0 * * *',
  $$SELECT public.run_scheduled_automation();$$
);
