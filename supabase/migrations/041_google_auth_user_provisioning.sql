-- ============================================================================
-- Migration 041: Google OAuth User Provisioning (public.users)
-- ============================================================================
-- Updates handle_new_auth_user() so first-time Google OAuth sign-ups
-- initialize full_name (falling back from full_name -> name -> email prefix)
-- and avatar_url (falling back from avatar_url -> picture), while preserving
-- existing user-edited profiles via ON CONFLICT (id) DO NOTHING.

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
  v_avatar_url text;
BEGIN
  v_raw_name := COALESCE(
    NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'full_name', '')), ''),
    NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'name', '')), ''),
    ''
  );
  v_email_prefix := trim(split_part(COALESCE(NEW.email, ''), '@', 1));

  IF char_length(v_raw_name) >= 2 THEN
    v_full_name := v_raw_name;
  ELSIF char_length(v_email_prefix) >= 2 THEN
    v_full_name := v_email_prefix;
  ELSE
    v_full_name := 'FlatMaates User';
  END IF;

  v_avatar_url := COALESCE(
    NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'avatar_url', '')), ''),
    NULLIF(trim(COALESCE(NEW.raw_user_meta_data ->> 'picture', '')), '')
  );

  INSERT INTO public.users (id, full_name, email, phone, avatar_url)
  VALUES (
    NEW.id,
    v_full_name,
    NULLIF(trim(COALESCE(NEW.email, '')), ''),
    NULLIF(trim(COALESCE(NEW.phone, '')), ''),
    v_avatar_url
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_auth_user() FROM PUBLIC;
