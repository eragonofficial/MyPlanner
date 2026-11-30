-- Migration: add_profile_custom_id.sql
-- Description: Adds unique custom_id to public.profiles, updates handle_new_user,
-- and provides SECURITY DEFINER RPC helpers for RLS-safe uniqueness checks.

-- 1. Add custom_id column to public.profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS custom_id TEXT;

CREATE INDEX IF NOT EXISTS idx_profiles_custom_id
  ON public.profiles (custom_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_custom_id_lower
  ON public.profiles (LOWER(custom_id))
  WHERE custom_id IS NOT NULL;

-- 2. Backfill missing custom_id values safely with collision resolution
DO $$
DECLARE
  r RECORD;
  candidate TEXT;
  suffix INT;
BEGIN
  FOR r IN
    SELECT id FROM public.profiles WHERE custom_id IS NULL OR TRIM(custom_id) = ''
  LOOP
    candidate := 'MP-' || LPAD(((ABS(HASHTEXT(r.id::TEXT)) % 900000) + 100000)::TEXT, 6, '0');
    suffix := 0;
    WHILE EXISTS (
      SELECT 1 FROM public.profiles
      WHERE custom_id IS NOT NULL
        AND LOWER(custom_id) = LOWER(candidate)
        AND id <> r.id
    ) LOOP
      suffix := suffix + 1;
      candidate := 'MP-' || LPAD(((ABS(HASHTEXT(r.id::TEXT || '_' || suffix::TEXT)) % 900000) + 100000)::TEXT, 6, '0');
    END LOOP;

    UPDATE public.profiles
    SET custom_id = candidate
    WHERE id = r.id;
  END LOOP;
END $$;

-- 3. Update handle_new_user() trigger function to populate custom_id
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_full_name TEXT;
  v_custom_id TEXT;
  v_phone TEXT;
  v_telegram_id BIGINT;
  v_telegram_username TEXT;
  v_avatar TEXT;
  v_suffix INT := 0;
BEGIN
  v_full_name := NULLIF(TRIM(COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'name',
    ''
  )), '');

  v_custom_id := NULLIF(TRIM(COALESCE(
    NEW.raw_user_meta_data->>'custom_id',
    ''
  )), '');

  IF v_custom_id IS NULL THEN
    v_custom_id := 'MP-' || LPAD(((ABS(HASHTEXT(NEW.id::TEXT)) % 900000) + 100000)::TEXT, 6, '0');
  END IF;

  WHILE EXISTS (
    SELECT 1 FROM public.profiles
    WHERE custom_id IS NOT NULL
      AND LOWER(custom_id) = LOWER(v_custom_id)
      AND id <> NEW.id
  ) LOOP
    v_suffix := v_suffix + 1;
    v_custom_id := 'MP-' || LPAD(((ABS(HASHTEXT(NEW.id::TEXT || '_' || v_suffix::TEXT)) % 900000) + 100000)::TEXT, 6, '0');
  END LOOP;

  v_phone := public.normalize_phone_e164(COALESCE(
    NULLIF(NEW.phone, ''),
    NEW.raw_user_meta_data->>'phone_number'
  ));

  IF (NEW.raw_user_meta_data->>'telegram_id') ~ '^[0-9]+$' THEN
    v_telegram_id := (NEW.raw_user_meta_data->>'telegram_id')::BIGINT;
  END IF;

  v_telegram_username := NULLIF(TRIM(COALESCE(
    NEW.raw_user_meta_data->>'username',
    NEW.raw_user_meta_data->>'telegram_username',
    ''
  )), '');

  v_avatar := NULLIF(TRIM(COALESCE(
    NEW.raw_user_meta_data->>'avatar_url',
    NEW.raw_user_meta_data->>'picture',
    ''
  )), '');

  INSERT INTO public.profiles (
    id,
    full_name,
    custom_id,
    email,
    phone_number,
    telegram_id,
    telegram_username,
    avatar_url
  )
  VALUES (
    NEW.id,
    v_full_name,
    v_custom_id,
    NEW.email,
    v_phone,
    v_telegram_id,
    v_telegram_username,
    v_avatar
  )
  ON CONFLICT (id) DO UPDATE SET
    full_name = COALESCE(EXCLUDED.full_name, public.profiles.full_name),
    custom_id = COALESCE(public.profiles.custom_id, EXCLUDED.custom_id),
    email = COALESCE(EXCLUDED.email, public.profiles.email),
    phone_number = COALESCE(EXCLUDED.phone_number, public.profiles.phone_number),
    telegram_id = COALESCE(EXCLUDED.telegram_id, public.profiles.telegram_id),
    telegram_username = COALESCE(EXCLUDED.telegram_username, public.profiles.telegram_username),
    avatar_url = COALESCE(EXCLUDED.avatar_url, public.profiles.avatar_url),
    updated_at = NOW();

  RETURN NEW;
END;
$$;

-- 4. RLS-safe SECURITY DEFINER uniqueness check RPCs
CREATE OR REPLACE FUNCTION public.is_custom_id_taken(p_custom_id TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_clean TEXT;
BEGIN
  v_clean := NULLIF(TRIM(p_custom_id), '');
  IF v_clean IS NULL THEN
    RETURN FALSE;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE custom_id IS NOT NULL
      AND LOWER(custom_id) = LOWER(v_clean)
      AND id <> auth.uid()
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.is_phone_number_taken(p_phone TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_norm TEXT;
BEGIN
  v_norm := public.normalize_phone_e164(p_phone);
  IF v_norm IS NULL THEN
    RETURN FALSE;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE phone_number IS NOT NULL
      AND phone_number = v_norm
      AND id <> auth.uid()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.is_custom_id_taken(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_phone_number_taken(TEXT) TO authenticated;
