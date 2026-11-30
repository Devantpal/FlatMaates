-- 001_extensions.sql
-- Phase 1: Core PostgreSQL extensions and shared trigger utilities.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Automatically maintains updated_at timestamps in UTC.
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;
