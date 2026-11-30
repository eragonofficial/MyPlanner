-- Migration: add_soft_delete_notes.sql
-- Description: Adds soft-delete columns (is_deleted, deleted_at) to public.notes for Trash / Deleted Plans

ALTER TABLE public.notes
  ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.notes
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_notes_user_deleted
  ON public.notes (user_id, is_deleted);
