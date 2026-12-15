-- ==============================================================================
-- KHEYRIKUM MOBILE APP — MIGRATION 16: ATTENDANCE TIMESTAMP & EXCUSE ALERTS
-- ==============================================================================
-- Idempotent migration adding:
--   1. public.student_attendance.recorded_at (TIMESTAMPTZ NOT NULL DEFAULT NOW())
--      + BEFORE INSERT OR UPDATE trigger to stamp exact check-in/update time.
--   2. AFTER INSERT trigger on public.absence_requests inserting localized
--      notifications into public.notifications for BOTH the assigned class
--      teacher AND all active admins/superadmins whenever a parent submits
--      an absence excuse.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. STUDENT ATTENDANCE TIMESTAMP COLUMN & TRIGGER
-- ------------------------------------------------------------------------------
ALTER TABLE public.student_attendance
    ADD COLUMN IF NOT EXISTS recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

UPDATE public.student_attendance
   SET recorded_at = COALESCE(created_at, NOW())
 WHERE recorded_at IS NULL;

CREATE OR REPLACE FUNCTION public.stamp_student_attendance_recorded_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        NEW.recorded_at := COALESCE(NEW.recorded_at, NOW());
    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.recorded_at IS NULL
           OR (
               NEW.recorded_at = OLD.recorded_at
               AND (
                   NEW.status IS DISTINCT FROM OLD.status
                   OR NEW.remarks IS DISTINCT FROM OLD.remarks
               )
           ) THEN
            NEW.recorded_at := NOW();
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_stamp_student_attendance_recorded_at
    ON public.student_attendance;

CREATE TRIGGER trg_stamp_student_attendance_recorded_at
BEFORE INSERT OR UPDATE ON public.student_attendance
FOR EACH ROW
EXECUTE FUNCTION public.stamp_student_attendance_recorded_at();

-- ------------------------------------------------------------------------------
-- 2. NOTIFY ASSIGNED TEACHER + ALL ADMINS/SUPERADMINS ON ABSENCE EXCUSE
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.notify_absence_request_submitted()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_teacher_id UUID;
    v_parent_name TEXT;
    v_student_name TEXT;
    v_class_name TEXT;
BEGIN
    SELECT h.teacher_id, h.name
      INTO v_teacher_id, v_class_name
      FROM public.halaqahs h
     WHERE h.id = NEW.halaqah_id
     LIMIT 1;

    IF v_teacher_id IS NULL AND NEW.student_id IS NOT NULL THEN
        SELECT h.teacher_id, h.name
          INTO v_teacher_id, v_class_name
          FROM public.students s
          JOIN public.halaqahs h ON h.id = s.halaqah_id
         WHERE s.id = NEW.student_id
         LIMIT 1;
    END IF;

    v_parent_name := COALESCE(NULLIF(TRIM(NEW.parent_name), ''), 'Parent');
    v_student_name := COALESCE(NULLIF(TRIM(NEW.student_name), ''), 'Student');
    v_class_name := COALESCE(NULLIF(TRIM(v_class_name), ''), NULLIF(TRIM(NEW.halaqah_name), ''), 'Class');

    INSERT INTO public.notifications (user_id, title, body, type, data)
    SELECT DISTINCT
        p.id,
        CASE LOWER(TRIM(COALESCE(p.preferred_language, 'en')))
            WHEN 'ar' THEN 'طلب إذن غياب جديد 📝'
            WHEN 'am' THEN 'አዲስ የመቅረት ይቅርታ ጥያቄ 📝'
            ELSE 'Absence Excuse Request 📝'
        END,
        CASE LOWER(TRIM(COALESCE(p.preferred_language, 'en')))
            WHEN 'ar' THEN format(
                'قدّم %s عذر غياب للطالب %s (%s).',
                v_parent_name,
                v_student_name,
                v_class_name
            )
            WHEN 'am' THEN format(
                '%s ለ%s የመቅረት ይቅርታ አቅርበዋል (%s)።',
                v_parent_name,
                v_student_name,
                v_class_name
            )
            ELSE format(
                '%s submitted an excuse for %s (%s).',
                v_parent_name,
                v_student_name,
                v_class_name
            )
        END,
        'absence_request',
        jsonb_build_object(
            'request_id', NEW.id,
            'student_id', NEW.student_id,
            'halaqah_id', NEW.halaqah_id,
            'halaqah_name', v_class_name,
            'date', NEW.date::text,
            'reason', NEW.reason,
            'template_key', 'absence_submitted',
            'params', jsonb_build_object(
                'parent_name', v_parent_name,
                'student_name', v_student_name
            )
        )
    FROM public.profiles p
    WHERE COALESCE(p.is_suspended, false) = false
      AND (NEW.parent_id IS NULL OR p.id <> NEW.parent_id)
      AND (
          p.role IN ('admin', 'superadmin')
          OR (v_teacher_id IS NOT NULL AND p.id = v_teacher_id)
      );

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_absence_request_submitted
    ON public.absence_requests;

CREATE TRIGGER trg_notify_absence_request_submitted
AFTER INSERT ON public.absence_requests
FOR EACH ROW
EXECUTE FUNCTION public.notify_absence_request_submitted();
