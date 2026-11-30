-- Migration: Permanent Account Deletion Cascade & Cleanup Rules
-- Note: PostgreSQL UUID (auth.users.id) and BIGSERIAL primary keys
-- guarantee that deleted user IDs are never reused for future accounts.

-- 1. Ensure public.profiles.id references auth.users(id) with ON DELETE CASCADE
DO $$
DECLARE
  v_constraint TEXT;
BEGIN
  FOR v_constraint IN
    SELECT tc.constraint_name
    FROM information_schema.table_constraints tc
    JOIN information_schema.key_column_usage kcu
      ON tc.constraint_name = kcu.constraint_name
     AND tc.table_schema = kcu.table_schema
    WHERE tc.table_schema = 'public'
      AND tc.table_name = 'profiles'
      AND tc.constraint_type = 'FOREIGN KEY'
      AND kcu.column_name = 'id'
  LOOP
    EXECUTE format('ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS %I', v_constraint);
  END LOOP;

  ALTER TABLE public.profiles
    ADD CONSTRAINT profiles_id_fkey
    FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
END $$;

-- Allow authenticated users to delete their own profile row directly if needed
DROP POLICY IF EXISTS "Users can delete their own profile" ON public.profiles;
CREATE POLICY "Users can delete their own profile"
  ON public.profiles
  FOR DELETE
  TO authenticated
  USING (auth.uid() = id);

-- 2. Ensure public.notes.user_id is UUID and references auth.users(id) ON DELETE CASCADE
ALTER TABLE public.notes
  ADD COLUMN IF NOT EXISTS user_id UUID;

DO $$
DECLARE
  v_data_type TEXT;
  v_constraint TEXT;
BEGIN
  SELECT data_type INTO v_data_type
  FROM information_schema.columns
  WHERE table_schema = 'public'
    AND table_name = 'notes'
    AND column_name = 'user_id';

  -- Convert TEXT user_id column safely if legacy schema stored it as TEXT
  IF v_data_type IS NOT NULL AND v_data_type <> 'uuid' THEN
    UPDATE public.notes
    SET user_id = NULL
    WHERE user_id IS NOT NULL
      AND user_id::TEXT !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';

    ALTER TABLE public.notes
      ALTER COLUMN user_id TYPE UUID USING user_id::UUID;
  END IF;

  -- Clean up any orphaned user_id values that no longer exist in auth.users
  DELETE FROM public.notes n
  WHERE n.user_id IS NOT NULL
    AND NOT EXISTS (
      SELECT 1 FROM auth.users u WHERE u.id = n.user_id
    );

  -- Drop any existing FK constraints on public.notes(user_id)
  FOR v_constraint IN
    SELECT tc.constraint_name
    FROM information_schema.table_constraints tc
    JOIN information_schema.key_column_usage kcu
      ON tc.constraint_name = kcu.constraint_name
     AND tc.table_schema = kcu.table_schema
    WHERE tc.table_schema = 'public'
      AND tc.table_name = 'notes'
      AND tc.constraint_type = 'FOREIGN KEY'
      AND kcu.column_name = 'user_id'
  LOOP
    EXECUTE format('ALTER TABLE public.notes DROP CONSTRAINT IF EXISTS %I', v_constraint);
  END LOOP;

  ALTER TABLE public.notes
    ADD CONSTRAINT notes_user_id_fkey
    FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
END $$;

CREATE INDEX IF NOT EXISTS idx_notes_user_id ON public.notes (user_id);

-- Ensure authenticated users can delete their own notes
DROP POLICY IF EXISTS "Users can delete their own notes" ON public.notes;
CREATE POLICY "Users can delete their own notes"
  ON public.notes
  FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);
