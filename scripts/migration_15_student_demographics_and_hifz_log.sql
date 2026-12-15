-- ==============================================================================
-- KHEYRIKUM MOBILE APP — MIGRATION 15: STUDENT DEMOGRAPHICS & HIFZ LOG SYNC
-- ==============================================================================
-- Idempotent migration adding:
--   1. public.students: city, woreda, education_status
--   2. public.hifz_records: juz_number, session_type ('sabaq' | 'sabqi' | 'manzil')
--   3. RLS UPDATE policy on public.hifz_records for teachers (offline upsert)
--   4. Trigger sync_student_current_hifz() keeping students.current_juz/surah/ayah
--      synchronized with the latest hifz_records log
--   5. Realtime publication for public.hifz_records
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. STUDENT ORIGIN & EDUCATION COLUMNS
-- ------------------------------------------------------------------------------
ALTER TABLE public.students
    ADD COLUMN IF NOT EXISTS city TEXT,
    ADD COLUMN IF NOT EXISTS woreda TEXT,
    ADD COLUMN IF NOT EXISTS education_status TEXT;

-- ------------------------------------------------------------------------------
-- 2. HIFZ RECORDS COLUMNS & INDEXES
-- ------------------------------------------------------------------------------
ALTER TABLE public.hifz_records
    ADD COLUMN IF NOT EXISTS juz_number INT,
    ADD COLUMN IF NOT EXISTS session_type TEXT NOT NULL DEFAULT 'sabaq';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chk_hifz_records_juz_range'
          AND conrelid = 'public.hifz_records'::regclass
    ) THEN
        ALTER TABLE public.hifz_records
            ADD CONSTRAINT chk_hifz_records_juz_range
            CHECK (juz_number IS NULL OR (juz_number BETWEEN 1 AND 30));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chk_hifz_records_session_type'
          AND conrelid = 'public.hifz_records'::regclass
    ) THEN
        ALTER TABLE public.hifz_records
            ADD CONSTRAINT chk_hifz_records_session_type
            CHECK (session_type IN ('sabaq', 'sabqi', 'manzil'));
    END IF;
END
$$;

CREATE INDEX IF NOT EXISTS idx_hifz_records_student_date_created
    ON public.hifz_records (student_id, session_date DESC, created_at DESC);

-- ------------------------------------------------------------------------------
-- 3. ALLOW TEACHERS TO UPDATE OWN HIFZ LOGS (SAFE OFFLINE UPSERT SUPPORT)
-- ------------------------------------------------------------------------------
DROP POLICY IF EXISTS "Teachers update own hifz" ON public.hifz_records;

CREATE POLICY "Teachers update own hifz"
ON public.hifz_records FOR UPDATE TO authenticated
USING (
    public.is_admin()
    OR (
        public.is_teacher()
        AND teacher_id = auth.uid()
        AND public.teaches_student(student_id)
    )
)
WITH CHECK (
    public.is_admin()
    OR (
        public.is_teacher()
        AND teacher_id = auth.uid()
        AND public.teaches_student(student_id)
    )
);

-- ------------------------------------------------------------------------------
-- 4. AUTO-SYNC STUDENT CURRENT QURAN MILESTONE FROM LATEST HIFZ RECORD
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.sync_student_current_hifz()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_max_date DATE;
    v_juz INT;
BEGIN
    SELECT MAX(session_date)
      INTO v_max_date
      FROM public.hifz_records
     WHERE student_id = NEW.student_id;

    IF NEW.session_date >= COALESCE(v_max_date, NEW.session_date) THEN
        SELECT COALESCE(
            NEW.juz_number,
            (SELECT current_juz FROM public.students WHERE id = NEW.student_id),
            30
        ) INTO v_juz;

        UPDATE public.students
           SET current_juz = GREATEST(1, LEAST(30, v_juz)),
               current_surah = GREATEST(1, LEAST(114, NEW.surah_number)),
               current_ayah = GREATEST(1, NEW.ayah_end)
         WHERE id = NEW.student_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_student_current_hifz ON public.hifz_records;

CREATE TRIGGER trg_sync_student_current_hifz
AFTER INSERT OR UPDATE ON public.hifz_records
FOR EACH ROW
EXECUTE FUNCTION public.sync_student_current_hifz();

-- ------------------------------------------------------------------------------
-- 5. REALTIME PUBLICATION FOR HIFZ RECORDS
-- ------------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
       AND NOT EXISTS (
           SELECT 1
           FROM pg_publication_tables
           WHERE pubname = 'supabase_realtime'
             AND schemaname = 'public'
             AND tablename = 'hifz_records'
       ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.hifz_records;
    END IF;
END
$$;
