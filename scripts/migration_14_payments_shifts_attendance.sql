-- ==============================================================================
-- MIGRATION 14: PAYMENTS PERFORMANCE, ETHIOPIAN BILLING, SPONSORSHIP,
--               MULTI-CLASS SHIFTS & TEACHER ATTENDANCE
-- ==============================================================================
-- Idempotent migration safe to run repeatedly in Supabase SQL Editor.
-- Covers:
--   1. Performance indexes on public.monthly_payments
--   2. Student enrollment_date + sponsorship & registration fee tracking
--   3. Enhanced monthly_payments columns + updated parent-update guard trigger
--   4. Automated monthly billing + daily parent reminders + 1-day overdue
--      Superadmin escalation (scheduled via pg_cron at 06:00 UTC / 09:00 EAT)
--   5. Two-shift multi-class halaqahs + non-wiping admin_set_teacher_halaqahs RPC
--   6. Teacher attendance table, server-timestamped check-in & approval RPCs
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. PAYMENTS PERFORMANCE INDEXES
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_monthly_payments_created_desc
    ON public.monthly_payments (created_at DESC);

CREATE INDEX IF NOT EXISTS idx_monthly_payments_parent_created
    ON public.monthly_payments (parent_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_monthly_payments_student_month
    ON public.monthly_payments (student_id, month_year);

CREATE INDEX IF NOT EXISTS idx_monthly_payments_status_due
    ON public.monthly_payments (status, due_date);

-- ------------------------------------------------------------------------------
-- 2. STUDENT START DATE, SPONSORSHIP & REGISTRATION FEE TRACKING
-- ------------------------------------------------------------------------------
ALTER TABLE public.students
    ADD COLUMN IF NOT EXISTS enrollment_date DATE,
    ADD COLUMN IF NOT EXISTS sponsorship_type TEXT NOT NULL DEFAULT 'none',
    ADD COLUMN IF NOT EXISTS monthly_tuition_amount NUMERIC(10, 2) NOT NULL DEFAULT 500.00,
    ADD COLUMN IF NOT EXISTS sponsored_discount_amount NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS registration_fee_paid BOOLEAN NOT NULL DEFAULT FALSE;

UPDATE public.students
SET enrollment_date = COALESCE(created_at::date, CURRENT_DATE)
WHERE enrollment_date IS NULL;

ALTER TABLE public.students
    ALTER COLUMN enrollment_date SET DEFAULT CURRENT_DATE,
    ALTER COLUMN enrollment_date SET NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'students_sponsorship_type_check'
          AND conrelid = 'public.students'::regclass
    ) THEN
        ALTER TABLE public.students
            ADD CONSTRAINT students_sponsorship_type_check
            CHECK (sponsorship_type IN ('none', 'full', 'partial'));
    END IF;
END $$;

-- ------------------------------------------------------------------------------
-- 3. ENHANCED MONTHLY_PAYMENTS COLUMNS & HARDENED PARENT GUARD TRIGGER
-- ------------------------------------------------------------------------------
ALTER TABLE public.monthly_payments
    ADD COLUMN IF NOT EXISTS calendar_type TEXT NOT NULL DEFAULT 'gregorian',
    ADD COLUMN IF NOT EXISTS ethiopian_month_label TEXT,
    ADD COLUMN IF NOT EXISTS sponsorship_type TEXT NOT NULL DEFAULT 'none',
    ADD COLUMN IF NOT EXISTS base_amount NUMERIC(10, 2),
    ADD COLUMN IF NOT EXISTS sponsorship_amount NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS registration_fee NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS fee_type TEXT NOT NULL DEFAULT 'monthly',
    ADD COLUMN IF NOT EXISTS last_reminded_date DATE,
    ADD COLUMN IF NOT EXISTS admin_overdue_alerted_at TIMESTAMPTZ;

UPDATE public.monthly_payments
SET base_amount = amount
WHERE base_amount IS NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'monthly_payments_calendar_type_check'
          AND conrelid = 'public.monthly_payments'::regclass
    ) THEN
        ALTER TABLE public.monthly_payments
            ADD CONSTRAINT monthly_payments_calendar_type_check
            CHECK (calendar_type IN ('gregorian', 'ethiopian'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'monthly_payments_sponsorship_type_check'
          AND conrelid = 'public.monthly_payments'::regclass
    ) THEN
        ALTER TABLE public.monthly_payments
            ADD CONSTRAINT monthly_payments_sponsorship_type_check
            CHECK (sponsorship_type IN ('none', 'full', 'partial'));
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'monthly_payments_fee_type_check'
          AND conrelid = 'public.monthly_payments'::regclass
    ) THEN
        ALTER TABLE public.monthly_payments
            ADD CONSTRAINT monthly_payments_fee_type_check
            CHECK (fee_type IN ('monthly', 'registration', 'monthly_with_registration'));
    END IF;
END $$;

CREATE OR REPLACE FUNCTION public.guard_monthly_payment_parent_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_db_role TEXT;
BEGIN
    v_db_role := current_setting('role', true);
    IF v_db_role IN ('service_role', 'postgres', 'supabase_admin') OR auth.uid() IS NULL THEN
        RETURN NEW;
    END IF;

    IF public.is_superadmin() THEN
        RETURN NEW;
    END IF;

    IF NEW.parent_id IS DISTINCT FROM OLD.parent_id
       OR NEW.student_id IS DISTINCT FROM OLD.student_id
       OR NEW.month_year IS DISTINCT FROM OLD.month_year
       OR NEW.amount IS DISTINCT FROM OLD.amount
       OR NEW.due_date IS DISTINCT FROM OLD.due_date
       OR NEW.fee_start_date IS DISTINCT FROM OLD.fee_start_date
       OR NEW.reviewed_at IS DISTINCT FROM OLD.reviewed_at
       OR NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by
       OR NEW.calendar_type IS DISTINCT FROM OLD.calendar_type
       OR NEW.ethiopian_month_label IS DISTINCT FROM OLD.ethiopian_month_label
       OR NEW.sponsorship_type IS DISTINCT FROM OLD.sponsorship_type
       OR NEW.base_amount IS DISTINCT FROM OLD.base_amount
       OR NEW.sponsorship_amount IS DISTINCT FROM OLD.sponsorship_amount
       OR NEW.registration_fee IS DISTINCT FROM OLD.registration_fee
       OR NEW.fee_type IS DISTINCT FROM OLD.fee_type
       OR NEW.admin_overdue_alerted_at IS DISTINCT FROM OLD.admin_overdue_alerted_at THEN
        RAISE EXCEPTION 'Parents can only attach a receipt to their pending tuition invoice.';
    END IF;

    IF NEW.status <> 'submitted' THEN
        RAISE EXCEPTION 'Parents can only transition invoice status to submitted.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_monthly_payment_parent_update ON public.monthly_payments;
CREATE TRIGGER trg_guard_monthly_payment_parent_update
BEFORE UPDATE ON public.monthly_payments
FOR EACH ROW
EXECUTE FUNCTION public.guard_monthly_payment_parent_update();

-- ------------------------------------------------------------------------------
-- 4. AUTOMATED MONTHLY BILLING, DAILY PARENT REMINDERS & 1-DAY ADMIN ESCALATION
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.dispatch_due_monthly_fee_reminders()
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_db_role TEXT;
    v_jwt_role TEXT;
    v_month_key TEXT;
    v_month_label TEXT;
    v_today_day INT;
    v_last_day INT;
    v_issued_count INT := 0;
    v_reminded_count INT := 0;
    v_admin_alert_count INT := 0;
BEGIN
    v_db_role := current_setting('role', true);
    v_jwt_role := COALESCE(
        NULLIF(current_setting('request.jwt.claims', true), '')::jsonb->>'role',
        NULLIF(current_setting('request.jwt.claim.role', true), ''),
        v_db_role
    );

    IF NOT (
        v_jwt_role = 'service_role'
        OR (auth.uid() IS NULL AND COALESCE(v_jwt_role, '') NOT IN ('anon', 'authenticated'))
        OR public.is_superadmin()
    ) THEN
        RAISE EXCEPTION 'Access denied: only system cron or superadmins may dispatch monthly fee reminders.';
    END IF;

    v_month_key := to_char(CURRENT_DATE, 'YYYY-MM');
    v_month_label := to_char(CURRENT_DATE, 'FMMonth YYYY');
    v_today_day := EXTRACT(DAY FROM CURRENT_DATE)::INT;
    v_last_day := EXTRACT(DAY FROM (date_trunc('month', CURRENT_DATE) + INTERVAL '1 month - 1 day'))::INT;

    -- Step A: Auto-generate monthly tuition invoice on each non-fully-sponsored student's anniversary day
    WITH student_targets AS (
        SELECT DISTINCT ON (s.id)
            s.id AS student_id,
            s.full_name AS student_name,
            ps.parent_id,
            COALESCE(s.enrollment_date, s.created_at::date, CURRENT_DATE) AS start_date,
            COALESCE(s.sponsorship_type, 'none') AS sponsorship_type,
            COALESCE(s.monthly_tuition_amount, 500.00) AS base_amount,
            CASE
                WHEN COALESCE(s.sponsorship_type, 'none') = 'partial'
                THEN LEAST(COALESCE(s.sponsored_discount_amount, 0.00), COALESCE(s.monthly_tuition_amount, 500.00))
                ELSE 0.00
            END AS sponsorship_amount
        FROM public.students s
        JOIN public.parent_students ps ON ps.student_id = s.id
        JOIN public.profiles pr ON pr.id = ps.parent_id
        WHERE COALESCE(pr.is_suspended, FALSE) = FALSE
          AND COALESCE(s.sponsorship_type, 'none') <> 'full'
          AND LEAST(
              EXTRACT(DAY FROM COALESCE(s.enrollment_date, s.created_at::date, CURRENT_DATE))::INT,
              v_last_day
          ) = v_today_day
          AND NOT EXISTS (
              SELECT 1
              FROM public.monthly_payments mp
              WHERE mp.student_id = s.id
                AND COALESCE(mp.fee_type, 'monthly') IN ('monthly', 'monthly_with_registration')
                AND (
                    mp.month_year = v_month_label
                    OR date_trunc('month', mp.due_date) = date_trunc('month', CURRENT_DATE)
                )
          )
        ORDER BY s.id, ps.created_at ASC
    ),
    created_invoices AS (
        INSERT INTO public.monthly_payments (
            parent_id,
            student_id,
            month_year,
            amount,
            due_date,
            fee_start_date,
            status,
            calendar_type,
            sponsorship_type,
            base_amount,
            sponsorship_amount,
            registration_fee,
            fee_type,
            last_reminded_date,
            last_reminded_month
        )
        SELECT
            st.parent_id,
            st.student_id,
            v_month_label,
            GREATEST(st.base_amount - st.sponsorship_amount, 0.00),
            CURRENT_DATE,
            st.start_date,
            'pending',
            'gregorian',
            st.sponsorship_type,
            st.base_amount,
            st.sponsorship_amount,
            0.00,
            'monthly',
            CURRENT_DATE,
            v_month_key
        FROM student_targets st
        WHERE GREATEST(st.base_amount - st.sponsorship_amount, 0.00) > 0
        RETURNING id, parent_id, student_id, month_year, amount, fee_start_date
    ),
    issued_notifs AS (
        INSERT INTO public.notifications (user_id, title, body, type, data)
        SELECT
            ci.parent_id,
            CASE LOWER(TRIM(COALESCE(pr.preferred_language, 'en')))
                WHEN 'ar' THEN 'رسوم دراسية جديدة مستحقة 💳'
                WHEN 'am' THEN 'አዲስ ወርሃዊ ክፍያ ተልኳል 💳'
                ELSE 'Monthly Tuition Fee Due 💳'
            END,
            CASE LOWER(TRIM(COALESCE(pr.preferred_language, 'en')))
                WHEN 'ar' THEN format(
                    'تم إصدار رسوم شهر %s للطالب %s بمبلغ %s بر.',
                    ci.month_year,
                    COALESCE(s.full_name, 'ابنكم'),
                    round(ci.amount, 0)::text
                )
                WHEN 'am' THEN format(
                    'ለ%s የ%s ወር ክፍያ (%s ብር) ተልኳል።',
                    COALESCE(s.full_name, 'ልጅዎ'),
                    ci.month_year,
                    round(ci.amount, 0)::text
                )
                ELSE format(
                    'Tuition for %s (%s ETB) has been issued for %s.',
                    ci.month_year,
                    round(ci.amount, 0)::text,
                    COALESCE(s.full_name, 'your child')
                )
            END,
            'payment_reminder',
            jsonb_build_object(
                'payment_id', ci.id,
                'student_id', ci.student_id,
                'month', ci.month_year,
                'template_key', 'monthly_tuition_due',
                'params', jsonb_build_object(
                    'student_name', COALESCE(s.full_name, ''),
                    'month', ci.month_year,
                    'amount', round(ci.amount, 0)::text,
                    'fee_start_date', ci.fee_start_date::text
                )
            )
        FROM created_invoices ci
        LEFT JOIN public.students s ON s.id = ci.student_id
        LEFT JOIN public.profiles pr ON pr.id = ci.parent_id
        WHERE ci.parent_id IS NOT NULL
        RETURNING id
    )
    SELECT COUNT(*) INTO v_issued_count FROM issued_notifs;

    -- Step B: Transition unpaid pending invoices past due_date to overdue
    UPDATE public.monthly_payments mp
    SET status = 'overdue',
        updated_at = NOW()
    WHERE mp.status = 'pending'
      AND mp.due_date < CURRENT_DATE;

    -- Step C: Send daily reminders to parents for every unpaid invoice on/after due_date
    WITH due_rows AS (
        UPDATE public.monthly_payments mp
        SET last_reminded_date = CURRENT_DATE,
            last_reminded_month = v_month_key,
            updated_at = NOW()
        FROM public.students s
        WHERE s.id = mp.student_id
          AND mp.status IN ('pending', 'overdue', 'rejected')
          AND COALESCE(s.sponsorship_type, 'none') <> 'full'
          AND mp.due_date <= CURRENT_DATE
          AND (mp.last_reminded_date IS NULL OR mp.last_reminded_date < CURRENT_DATE)
        RETURNING mp.id, mp.parent_id, mp.student_id, mp.month_year, mp.amount
    ),
    inserted_notifs AS (
        INSERT INTO public.notifications (user_id, title, body, type, data)
        SELECT
            dr.parent_id,
            CASE LOWER(TRIM(COALESCE(pr.preferred_language, 'en')))
                WHEN 'ar' THEN 'تذكير بالرسوم الشهرية 💳'
                WHEN 'am' THEN 'ወርሃዊ የትምህርት ክፍያ ማስታወሻ 💳'
                ELSE 'Monthly Tuition Reminder 💳'
            END AS title,
            CASE LOWER(TRIM(COALESCE(pr.preferred_language, 'en')))
                WHEN 'ar' THEN format(
                    'تستحق رسوم الطالب %s لشهر %s بمبلغ %s بر. يرجى السداد ورفع إيصال التحويل.',
                    COALESCE(s.full_name, 'ابنكم'),
                    dr.month_year,
                    round(dr.amount, 0)::text
                )
                WHEN 'am' THEN format(
                    'የ%s የ%s ወርሃዊ ክፍያ (%s ብር) ደርሷል። እባክዎ ከፍለው ደረሰኙን ይስቀሉ።',
                    COALESCE(s.full_name, 'ልጅዎ'),
                    dr.month_year,
                    round(dr.amount, 0)::text
                )
                ELSE format(
                    'Tuition for %s (%s — %s ETB) is due. Please submit your payment and upload your receipt.',
                    COALESCE(s.full_name, 'your child'),
                    dr.month_year,
                    round(dr.amount, 0)::text
                )
            END AS body,
            'payment_reminder',
            jsonb_build_object(
                'payment_id', dr.id,
                'student_id', dr.student_id,
                'month', dr.month_year,
                'template_key', 'monthly_tuition_reminder',
                'params', jsonb_build_object(
                    'student_name', COALESCE(s.full_name, ''),
                    'month', dr.month_year,
                    'amount', round(dr.amount, 0)::text
                )
            )
        FROM due_rows dr
        LEFT JOIN public.students s ON s.id = dr.student_id
        LEFT JOIN public.profiles pr ON pr.id = dr.parent_id
        WHERE dr.parent_id IS NOT NULL
        RETURNING id
    )
    SELECT COUNT(*) INTO v_reminded_count FROM inserted_notifs;

    -- Step D: One-time Superadmin alert when an unpaid invoice hits 1+ day overdue
    WITH overdue_for_admin AS (
        UPDATE public.monthly_payments mp
        SET admin_overdue_alerted_at = NOW(),
            updated_at = NOW()
        FROM public.students s
        WHERE s.id = mp.student_id
          AND mp.status IN ('pending', 'overdue', 'rejected')
          AND COALESCE(s.sponsorship_type, 'none') <> 'full'
          AND mp.due_date <= (CURRENT_DATE - INTERVAL '1 day')::date
          AND mp.admin_overdue_alerted_at IS NULL
        RETURNING mp.id, mp.parent_id, mp.student_id, mp.month_year, mp.amount
    ),
    admin_recipients AS (
        SELECT p.id, LOWER(TRIM(COALESCE(p.preferred_language, 'en'))) AS lang
        FROM public.profiles p
        WHERE p.role::text = 'superadmin'
          AND COALESCE(p.is_suspended, FALSE) = FALSE
    ),
    admin_notifs AS (
        INSERT INTO public.notifications (user_id, title, body, type, data)
        SELECT
            ar.id,
            CASE ar.lang
                WHEN 'ar' THEN 'تنبيه تأخر سداد طالب ⚠️'
                WHEN 'am' THEN 'የዘገየ የተማሪ ክፍያ ማንቂያ ⚠️'
                ELSE 'Overdue Student Payment Alert ⚠️'
            END,
            CASE ar.lang
                WHEN 'ar' THEN format(
                    'تأخر سداد رسوم الطالب %s (%s — %s بر) عن موعد الاستحقاق (ولي الأمر: %s).',
                    COALESCE(s.full_name, 'طالب'),
                    oa.month_year,
                    round(oa.amount, 0)::text,
                    COALESCE(NULLIF(TRIM(pp.full_name), ''), pp.email, 'ولي الأمر')
                )
                WHEN 'am' THEN format(
                    'የ%s የ%s ክፍያ (%s ብር) ከመክፈያ ቀን አልፏል (ወላጅ፦ %s)።',
                    COALESCE(s.full_name, 'ተማሪ'),
                    oa.month_year,
                    round(oa.amount, 0)::text,
                    COALESCE(NULLIF(TRIM(pp.full_name), ''), pp.email, 'ወላጅ')
                )
                ELSE format(
                    '%s has not paid %s tuition (%s ETB) 1 day after due date (Parent: %s).',
                    COALESCE(s.full_name, 'Student'),
                    oa.month_year,
                    round(oa.amount, 0)::text,
                    COALESCE(NULLIF(TRIM(pp.full_name), ''), pp.email, 'Parent')
                )
            END,
            'payment_overdue_admin',
            jsonb_build_object(
                'payment_id', oa.id,
                'student_id', oa.student_id,
                'month', oa.month_year,
                'template_key', 'payment_overdue_admin',
                'params', jsonb_build_object(
                    'student_name', COALESCE(s.full_name, ''),
                    'parent_name', COALESCE(NULLIF(TRIM(pp.full_name), ''), pp.email, ''),
                    'month', oa.month_year,
                    'amount', round(oa.amount, 0)::text
                )
            )
        FROM overdue_for_admin oa
        CROSS JOIN admin_recipients ar
        LEFT JOIN public.students s ON s.id = oa.student_id
        LEFT JOIN public.profiles pp ON pp.id = oa.parent_id
        RETURNING id
    )
    SELECT COUNT(*) INTO v_admin_alert_count FROM admin_notifs;

    RETURN v_issued_count + v_reminded_count + v_admin_alert_count;
END;
$$;

REVOKE ALL ON FUNCTION public.dispatch_due_monthly_fee_reminders() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.dispatch_due_monthly_fee_reminders() FROM anon;
GRANT EXECUTE ON FUNCTION public.dispatch_due_monthly_fee_reminders() TO authenticated, service_role;

DO $$
DECLARE
    v_existing_job_id BIGINT;
BEGIN
    IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
        SELECT jobid INTO v_existing_job_id
        FROM cron.job
        WHERE jobname = 'kheyrukum_monthly_fee_reminders'
        LIMIT 1;

        IF v_existing_job_id IS NOT NULL THEN
            PERFORM cron.unschedule(v_existing_job_id);
        END IF;

        PERFORM cron.schedule(
            'kheyrukum_monthly_fee_reminders',
            '0 6 * * *',
            'SELECT public.dispatch_due_monthly_fee_reminders();'
        );
    END IF;
END $$;

-- ------------------------------------------------------------------------------
-- 5. MULTI-CLASS & TWO-SHIFT SUPPORT ON HALAQAHS + ASSIGNMENT RPCs
-- ------------------------------------------------------------------------------
ALTER TABLE public.halaqahs
    ADD COLUMN IF NOT EXISTS shift TEXT NOT NULL DEFAULT 'morning';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'halaqahs_shift_check'
          AND conrelid = 'public.halaqahs'::regclass
    ) THEN
        ALTER TABLE public.halaqahs
            ADD CONSTRAINT halaqahs_shift_check
            CHECK (shift IN ('morning', 'afternoon'));
    END IF;
END $$;

CREATE OR REPLACE FUNCTION public.admin_set_teacher_halaqahs(
    p_teacher_id UUID,
    p_halaqah_ids UUID[]
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_clean_ids UUID[];
    v_displaced_ids UUID[];
    v_disp_id UUID;
    v_primary RECORD;
BEGIN
    IF NOT public.is_admin() THEN
        RETURN jsonb_build_object('success', false, 'message', 'Only center administrators can assign classes.');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_teacher_id AND role::text = 'teacher') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Teacher profile not found.');
    END IF;

    v_clean_ids := COALESCE(p_halaqah_ids, ARRAY[]::UUID[]);

    -- Track any teachers being displaced from classes now assigned to p_teacher_id
    SELECT COALESCE(ARRAY_AGG(DISTINCT h.teacher_id), ARRAY[]::UUID[])
    INTO v_displaced_ids
    FROM public.halaqahs h
    WHERE h.id = ANY(v_clean_ids)
      AND h.teacher_id IS NOT NULL
      AND h.teacher_id <> p_teacher_id;

    -- Remove p_teacher_id from classes not in the new target list
    UPDATE public.halaqahs
    SET teacher_id = NULL
    WHERE teacher_id = p_teacher_id
      AND NOT (id = ANY(v_clean_ids));

    -- Assign selected classes to p_teacher_id
    IF COALESCE(array_length(v_clean_ids, 1), 0) > 0 THEN
        UPDATE public.halaqahs
        SET teacher_id = p_teacher_id
        WHERE id = ANY(v_clean_ids);
    END IF;

    -- Sync p_teacher_id legacy primary halaqah_id/halaqah_name on profiles
    SELECT h.id, h.name INTO v_primary
    FROM public.halaqahs h
    WHERE h.teacher_id = p_teacher_id
    ORDER BY h.shift ASC, h.name ASC
    LIMIT 1;

    UPDATE public.profiles
    SET halaqah_id = v_primary.id,
        halaqah_name = v_primary.name,
        updated_at = NOW()
    WHERE id = p_teacher_id;

    -- Recalculate primary class on any displaced teachers
    FOREACH v_disp_id IN ARRAY v_displaced_ids
    LOOP
        SELECT h.id, h.name INTO v_primary
        FROM public.halaqahs h
        WHERE h.teacher_id = v_disp_id
        ORDER BY h.shift ASC, h.name ASC
        LIMIT 1;

        UPDATE public.profiles
        SET halaqah_id = v_primary.id,
            halaqah_name = v_primary.name,
            updated_at = NOW()
        WHERE id = v_disp_id;
    END LOOP;

    RETURN jsonb_build_object(
        'success', true,
        'halaqah_ids', v_clean_ids,
        'message', 'Class assignments updated successfully.'
    );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_teacher_halaqahs(UUID, UUID[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_teacher_halaqahs(UUID, UUID[]) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_assign_teacher_halaqah(
    p_teacher_id UUID,
    p_halaqah_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_halaqah_name TEXT;
    v_prev_teacher_id UUID;
    v_primary RECORD;
BEGIN
    IF NOT public.is_admin() THEN
        RETURN jsonb_build_object('success', false, 'message', 'Only center administrators can assign classes.');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_teacher_id AND role::text = 'teacher') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Teacher profile not found.');
    END IF;

    IF p_halaqah_id IS NULL THEN
        UPDATE public.halaqahs SET teacher_id = NULL WHERE teacher_id = p_teacher_id;
        UPDATE public.profiles
        SET halaqah_id = NULL, halaqah_name = NULL, updated_at = NOW()
        WHERE id = p_teacher_id;

        RETURN jsonb_build_object(
            'success', true,
            'halaqah_id', NULL,
            'halaqah_name', NULL,
            'message', 'Teacher unassigned from all classes.'
        );
    END IF;

    SELECT name, teacher_id INTO v_halaqah_name, v_prev_teacher_id
    FROM public.halaqahs
    WHERE id = p_halaqah_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'message', 'Selected class was not found.');
    END IF;

    -- Assign without wiping teacher's other classes
    UPDATE public.halaqahs
    SET teacher_id = p_teacher_id
    WHERE id = p_halaqah_id;

    SELECT h.id, h.name INTO v_primary
    FROM public.halaqahs h
    WHERE h.teacher_id = p_teacher_id
    ORDER BY h.shift ASC, h.name ASC
    LIMIT 1;

    UPDATE public.profiles
    SET halaqah_id = v_primary.id,
        halaqah_name = v_primary.name,
        updated_at = NOW()
    WHERE id = p_teacher_id;

    IF v_prev_teacher_id IS NOT NULL AND v_prev_teacher_id <> p_teacher_id THEN
        SELECT h.id, h.name INTO v_primary
        FROM public.halaqahs h
        WHERE h.teacher_id = v_prev_teacher_id
        ORDER BY h.shift ASC, h.name ASC
        LIMIT 1;

        UPDATE public.profiles
        SET halaqah_id = v_primary.id,
            halaqah_name = v_primary.name,
            updated_at = NOW()
        WHERE id = v_prev_teacher_id;
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'halaqah_id', p_halaqah_id,
        'halaqah_name', v_halaqah_name,
        'message', 'Class assigned successfully.'
    );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_assign_teacher_halaqah(UUID, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_assign_teacher_halaqah(UUID, UUID) TO authenticated;

-- ------------------------------------------------------------------------------
-- 6. TEACHER ATTENDANCE TABLE, RLS & SERVER-TIMESTAMPED RPCs
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.teacher_attendance (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    teacher_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    halaqah_id UUID REFERENCES public.halaqahs(id) ON DELETE SET NULL,
    session_date DATE NOT NULL DEFAULT CURRENT_DATE,
    shift TEXT NOT NULL DEFAULT 'morning' CHECK (shift IN ('morning', 'afternoon')),
    checked_in_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'present', 'late', 'absent', 'excused', 'rejected')),
    notes TEXT,
    reviewed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    reviewed_by_name TEXT,
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (teacher_id, session_date, shift)
);

CREATE INDEX IF NOT EXISTS idx_teacher_attendance_date_shift
    ON public.teacher_attendance (session_date DESC, shift);

CREATE INDEX IF NOT EXISTS idx_teacher_attendance_teacher_date
    ON public.teacher_attendance (teacher_id, session_date DESC);

ALTER TABLE public.teacher_attendance ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins manage teacher attendance" ON public.teacher_attendance;
DROP POLICY IF EXISTS "Teachers read own attendance" ON public.teacher_attendance;

CREATE POLICY "Admins manage teacher attendance"
ON public.teacher_attendance FOR ALL TO authenticated
USING (public.is_admin())
WITH CHECK (public.is_admin());

CREATE POLICY "Teachers read own attendance"
ON public.teacher_attendance FOR SELECT TO authenticated
USING (public.is_active_user() AND teacher_id = auth.uid());

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
        IF NOT EXISTS (
            SELECT 1 FROM pg_publication_tables
            WHERE pubname = 'supabase_realtime'
              AND schemaname = 'public'
              AND tablename = 'teacher_attendance'
        ) THEN
            ALTER PUBLICATION supabase_realtime ADD TABLE public.teacher_attendance;
        END IF;
    END IF;
END $$;

CREATE OR REPLACE FUNCTION public.teacher_log_attendance(
    p_shift TEXT,
    p_halaqah_id UUID DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_shift TEXT;
    v_teacher RECORD;
    v_halaqah_id UUID := p_halaqah_id;
    v_halaqah_name TEXT := '';
    v_existing RECORD;
    v_inserted RECORD;
    v_time_label TEXT;
BEGIN
    IF NOT public.is_active_user() OR NOT public.is_teacher() THEN
        RETURN jsonb_build_object('success', false, 'message', 'Active teacher account required.');
    END IF;

    v_shift := LOWER(TRIM(COALESCE(p_shift, '')));
    IF v_shift NOT IN ('morning', 'afternoon') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Shift must be morning or afternoon.');
    END IF;

    SELECT id, full_name, email INTO v_teacher
    FROM public.profiles
    WHERE id = auth.uid();

    SELECT * INTO v_existing
    FROM public.teacher_attendance
    WHERE teacher_id = auth.uid()
      AND session_date = CURRENT_DATE
      AND shift = v_shift;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'You have already logged attendance for this shift today.',
            'record', to_jsonb(v_existing)
        );
    END IF;

    IF v_halaqah_id IS NULL THEN
        SELECT id, name INTO v_halaqah_id, v_halaqah_name
        FROM public.halaqahs
        WHERE teacher_id = auth.uid()
          AND shift = v_shift
        ORDER BY name ASC
        LIMIT 1;
    ELSE
        SELECT name INTO v_halaqah_name
        FROM public.halaqahs
        WHERE id = v_halaqah_id;
    END IF;

    INSERT INTO public.teacher_attendance (
        teacher_id,
        halaqah_id,
        session_date,
        shift,
        checked_in_at,
        status,
        notes
    )
    VALUES (
        auth.uid(),
        v_halaqah_id,
        CURRENT_DATE,
        v_shift,
        NOW(),
        'pending',
        NULLIF(TRIM(COALESCE(p_notes, '')), '')
    )
    RETURNING * INTO v_inserted;

    v_time_label := to_char(v_inserted.checked_in_at AT TIME ZONE 'Africa/Addis_Ababa', 'HH12:MI AM');

    INSERT INTO public.notifications (user_id, title, body, type, data)
    SELECT
        adm.id,
        CASE LOWER(TRIM(COALESCE(adm.preferred_language, 'en')))
            WHEN 'ar' THEN 'تسجيل حضور معلم بانتظار الاعتماد 📋'
            WHEN 'am' THEN 'የመምህር ክትትል ማረጋገጫ ይጠብቃል 📋'
            ELSE 'Teacher Check-In Awaiting Approval 📋'
        END,
        CASE LOWER(TRIM(COALESCE(adm.preferred_language, 'en')))
            WHEN 'ar' THEN format(
                'سجّل الأستاذ %s حضوره (%s) الساعة %s.',
                COALESCE(NULLIF(TRIM(v_teacher.full_name), ''), v_teacher.email, 'المعلم'),
                CASE v_shift WHEN 'afternoon' THEN 'الفترة المسائية' ELSE 'الفترة الصباحية' END,
                v_time_label
            )
            WHEN 'am' THEN format(
                'መምህር %s (%s) በ%s ክትትል አስመዝግበዋል።',
                COALESCE(NULLIF(TRIM(v_teacher.full_name), ''), v_teacher.email, 'መምህር'),
                CASE v_shift WHEN 'afternoon' THEN 'የከሰዓት ፈረቃ' ELSE 'የጠዋት ፈረቃ' END,
                v_time_label
            )
            ELSE format(
                '%s checked in for the %s shift at %s.',
                COALESCE(NULLIF(TRIM(v_teacher.full_name), ''), v_teacher.email, 'Teacher'),
                v_shift,
                v_time_label
            )
        END,
        'teacher_attendance_submitted',
        jsonb_build_object(
            'attendance_id', v_inserted.id,
            'teacher_id', auth.uid(),
            'shift', v_shift,
            'session_date', v_inserted.session_date::text,
            'template_key', 'teacher_attendance_submitted',
            'params', jsonb_build_object(
                'teacher_name', COALESCE(NULLIF(TRIM(v_teacher.full_name), ''), v_teacher.email, ''),
                'shift', v_shift,
                'time', v_time_label,
                'halaqah_name', COALESCE(v_halaqah_name, '')
            )
        )
    FROM public.profiles adm
    WHERE adm.role::text IN ('admin', 'superadmin')
      AND COALESCE(adm.is_suspended, FALSE) = FALSE;

    RETURN jsonb_build_object(
        'success', true,
        'record', jsonb_set(
            to_jsonb(v_inserted),
            '{teacher_name}',
            to_jsonb(COALESCE(NULLIF(TRIM(v_teacher.full_name), ''), v_teacher.email, 'Teacher'))
        )
    );
END;
$$;

REVOKE ALL ON FUNCTION public.teacher_log_attendance(TEXT, UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.teacher_log_attendance(TEXT, UUID, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_review_teacher_attendance(
    p_attendance_id UUID,
    p_status TEXT,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_status TEXT;
    v_admin RECORD;
    v_reviewer_name TEXT;
    v_updated RECORD;
    v_teacher RECORD;
BEGIN
    IF NOT public.is_admin() THEN
        RETURN jsonb_build_object('success', false, 'message', 'Only administrators can review teacher attendance.');
    END IF;

    v_status := LOWER(TRIM(COALESCE(p_status, '')));
    IF v_status NOT IN ('present', 'late', 'absent', 'excused', 'rejected') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Invalid attendance review status.');
    END IF;

    SELECT id, full_name, email INTO v_admin
    FROM public.profiles
    WHERE id = auth.uid();

    v_reviewer_name := COALESCE(NULLIF(TRIM(v_admin.full_name), ''), v_admin.email, 'Admin');

    UPDATE public.teacher_attendance
    SET status = v_status,
        notes = COALESCE(NULLIF(TRIM(COALESCE(p_notes, '')), ''), notes),
        reviewed_by = auth.uid(),
        reviewed_by_name = v_reviewer_name,
        reviewed_at = NOW(),
        updated_at = NOW()
    WHERE id = p_attendance_id
    RETURNING * INTO v_updated;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'message', 'Teacher attendance record not found.');
    END IF;

    SELECT id, preferred_language INTO v_teacher
    FROM public.profiles
    WHERE id = v_updated.teacher_id;

    IF FOUND THEN
        INSERT INTO public.notifications (user_id, title, body, type, data)
        VALUES (
            v_teacher.id,
            CASE LOWER(TRIM(COALESCE(v_teacher.preferred_language, 'en')))
                WHEN 'ar' THEN 'تمت مراجعة حضورك ✓'
                WHEN 'am' THEN 'የክትትል ሁኔታዎ ታይቷል ✓'
                ELSE 'Attendance Status Updated ✓'
            END,
            CASE LOWER(TRIM(COALESCE(v_teacher.preferred_language, 'en')))
                WHEN 'ar' THEN format(
                    'تم تحديث حضورك ليوم %s (%s) إلى: %s.',
                    v_updated.session_date::text,
                    CASE v_updated.shift WHEN 'afternoon' THEN 'المساء' ELSE 'الصباح' END,
                    v_status
                )
                WHEN 'am' THEN format(
                    'የ%s (%s) ክትትልዎ %s ተብሎ ተረጋግጧል።',
                    v_updated.session_date::text,
                    CASE v_updated.shift WHEN 'afternoon' THEN 'ከሰዓት' ELSE 'ጠዋት' END,
                    v_status
                )
                ELSE format(
                    'Your %s shift attendance on %s was marked as %s.',
                    v_updated.shift,
                    v_updated.session_date::text,
                    v_status
                )
            END,
            'teacher_attendance_reviewed',
            jsonb_build_object(
                'attendance_id', v_updated.id,
                'shift', v_updated.shift,
                'status', v_status,
                'date', v_updated.session_date::text,
                'template_key', 'teacher_attendance_reviewed',
                'params', jsonb_build_object(
                    'shift', v_updated.shift,
                    'status', v_status,
                    'date', v_updated.session_date::text
                )
            )
        );
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'record', to_jsonb(v_updated)
    );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_review_teacher_attendance(UUID, TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_review_teacher_attendance(UUID, TEXT, TEXT) TO authenticated;

NOTIFY pgrst, 'reload schema';
