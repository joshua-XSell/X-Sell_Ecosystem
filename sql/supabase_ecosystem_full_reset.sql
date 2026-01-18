BEGIN;

DO $$
DECLARE
  confirm_token text := 'BLOCKED';
BEGIN
  -- Safety guard:
  -- Option A: Edit confirm_token above to EXACTLY 'YES_DELETE_EVERYTHING' and re-run.
  -- Option B: In the same SQL session run:
  --   SET app.ecosystem_reset_confirm = 'YES_DELETE_EVERYTHING';
  IF confirm_token <> 'YES_DELETE_EVERYTHING'
     AND COALESCE(current_setting('app.ecosystem_reset_confirm', true), '') <> 'YES_DELETE_EVERYTHING' THEN
    RAISE EXCEPTION 'Reset blocked. Either edit confirm_token to YES_DELETE_EVERYTHING, or SET app.ecosystem_reset_confirm = ''YES_DELETE_EVERYTHING'' in the same session.';
  END IF;
END;
$$;

DO $$
BEGIN
  -- (guard moved to the block above)
END;
$$;

DO $$
DECLARE
  stmt text;
BEGIN
  SELECT 'TRUNCATE TABLE ' || string_agg(format('%I.%I', schemaname, tablename), ', ') || ' RESTART IDENTITY CASCADE;'
    INTO stmt
  FROM pg_tables
  WHERE schemaname = 'public'
    AND tablename NOT IN ('schema_migrations');

  IF stmt IS NOT NULL THEN
    EXECUTE stmt;
  END IF;
END;
$$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'storage' AND tablename = 'objects') THEN
    EXECUTE 'TRUNCATE TABLE storage.objects RESTART IDENTITY CASCADE;';
  END IF;

  IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'storage' AND tablename = 'buckets') THEN
    EXECUTE 'TRUNCATE TABLE storage.buckets RESTART IDENTITY CASCADE;';
  END IF;
END;
$$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'auth' AND tablename = 'users') THEN
    BEGIN
      EXECUTE 'TRUNCATE TABLE auth.users RESTART IDENTITY CASCADE;';
    EXCEPTION WHEN others THEN
      EXECUTE 'DELETE FROM auth.users;';
    END;
  END IF;
END;
$$;

NOTIFY pgrst, 'reload schema';

COMMIT;
