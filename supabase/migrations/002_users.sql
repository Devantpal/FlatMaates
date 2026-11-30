-- 002_users.sql
-- Phase 1: Application-level user profile table linked to Supabase auth.users.
-- Supabase Auth owns credentials; public.users owns profile metadata only.

CREATE TABLE public.users (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE RESTRICT,
  full_name text NOT NULL CHECK (char_length(trim(full_name)) >= 2),
  email text UNIQUE,
  phone text UNIQUE,
  avatar_url text,
  upi_id text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_users_updated_at
  BEFORE UPDATE ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Automatically provision a public.users profile when a user registers via Supabase Auth.
-- SECURITY DEFINER justification: auth.users triggers run outside normal client RLS context
-- and prevent clients from forging profile rows for arbitrary user IDs.
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_temp
AS $$
DECLARE
  v_raw_name text;
  v_email_prefix text;
  v_full_name text;
BEGIN
  v_raw_name := trim(COALESCE(NEW.raw_user_meta_data ->> 'full_name', ''));
  v_email_prefix := trim(split_part(COALESCE(NEW.email, ''), '@', 1));

  IF char_length(v_raw_name) >= 2 THEN
    v_full_name := v_raw_name;
  ELSIF char_length(v_email_prefix) >= 2 THEN
    v_full_name := v_email_prefix;
  ELSE
    v_full_name := 'FlatMaates User';
  END IF;

  INSERT INTO public.users (id, full_name, email, phone)
  VALUES (
    NEW.id,
    v_full_name,
    NULLIF(trim(COALESCE(NEW.email, '')), ''),
    NULLIF(trim(COALESCE(NEW.phone, '')), '')
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_auth_user() FROM PUBLIC;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_auth_user();
