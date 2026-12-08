-- ==============================================================================
-- MIGRATION 13: FIX PARENT MESSAGING RLS, AUTO-SYNC PREVIEW & CONTACTS RPCs
-- ==============================================================================
-- Idempotent migration safe to run repeatedly in the Supabase SQL Editor.
-- Fixes:
--   1. Backfills conversation_participants from legacy participant_ids arrays.
--   2. Re-asserts non-recursive membership helpers and messaging RLS policies.
--   3. Adds a SECURITY DEFINER trigger to sync conversations.last_message /
--      last_message_time automatically on INSERT INTO public.messages so
--      non-admin message sends never fail on a secondary conversations UPDATE.
--   4. Upgrades get_messageable_contacts() and create_direct_conversation() so
--      Parents can always message active Directors/Admins and their children's
--      Ustazs (matching via parent_students, students.parent_id, or parent_email;
--      teacher matched via halaqahs.teacher_id, profiles.halaqah_id, or halaqah_name).
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. BACKFILL MISSING CONVERSATION PARTICIPANTS
-- ------------------------------------------------------------------------------
INSERT INTO public.conversation_participants (conversation_id, user_id)
SELECT c.id, p.id
FROM public.conversations c
CROSS JOIN LATERAL UNNEST(COALESCE(c.participant_ids, '{}')) AS raw_uid
JOIN public.profiles p ON p.id::text = raw_uid
ON CONFLICT (conversation_id, user_id) DO NOTHING;

-- ------------------------------------------------------------------------------
-- 2. NON-RECURSIVE MEMBERSHIP HELPERS & MESSAGING RLS POLICIES
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_conversation_participant(p_conversation_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT public.is_active_user()
       AND (
           EXISTS (
               SELECT 1
               FROM public.conversation_participants cp
               WHERE cp.conversation_id = p_conversation_id
                 AND cp.user_id = auth.uid()
           )
           OR EXISTS (
               SELECT 1
               FROM public.conversations c
               WHERE c.id = p_conversation_id
                 AND auth.uid()::text = ANY(COALESCE(c.participant_ids, '{}'))
           )
       );
$$;

REVOKE ALL ON FUNCTION public.is_conversation_participant(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_conversation_participant(UUID) TO authenticated;

ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Participants and admins view conversations" ON public.conversations;
DROP POLICY IF EXISTS "Participants and admins update conversations" ON public.conversations;

CREATE POLICY "Participants and admins view conversations"
ON public.conversations FOR SELECT TO authenticated
USING (
    public.is_active_user()
    AND (
        public.is_admin()
        OR public.is_conversation_participant(id)
    )
);

CREATE POLICY "Participants and admins update conversations"
ON public.conversations FOR UPDATE TO authenticated
USING (
    public.is_active_user()
    AND (
        public.is_admin()
        OR public.is_conversation_participant(id)
    )
)
WITH CHECK (
    public.is_active_user()
    AND (
        public.is_admin()
        OR public.is_conversation_participant(id)
    )
);

DROP POLICY IF EXISTS "Participants read messages" ON public.messages;
DROP POLICY IF EXISTS "Participants send messages" ON public.messages;
DROP POLICY IF EXISTS "Senders update own messages" ON public.messages;
DROP POLICY IF EXISTS "Senders delete own messages" ON public.messages;

CREATE POLICY "Participants read messages"
ON public.messages FOR SELECT TO authenticated
USING (
    public.is_active_user()
    AND (
        public.is_admin()
        OR public.is_conversation_participant(conversation_id)
    )
);

CREATE POLICY "Participants send messages"
ON public.messages FOR INSERT TO authenticated
WITH CHECK (
    public.is_active_user()
    AND sender_id = auth.uid()
    AND (
        public.is_admin()
        OR public.is_conversation_participant(conversation_id)
    )
);

CREATE POLICY "Senders update own messages"
ON public.messages FOR UPDATE TO authenticated
USING (
    public.is_active_user()
    AND (sender_id = auth.uid() OR public.is_admin())
)
WITH CHECK (
    public.is_active_user()
    AND (sender_id = auth.uid() OR public.is_admin())
);

CREATE POLICY "Senders delete own messages"
ON public.messages FOR DELETE TO authenticated
USING (
    public.is_admin()
    OR (public.is_active_user() AND sender_id = auth.uid())
);

-- ------------------------------------------------------------------------------
-- 3. AUTO-SYNC CONVERSATION PREVIEW ON MESSAGE INSERT
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_messages_sync_conversation_preview()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_preview TEXT;
BEGIN
    v_preview := CASE COALESCE(NEW.message_type, 'text')
        WHEN 'voice' THEN '🎤 Voice message'
        WHEN 'image' THEN '📷 Photo'
        WHEN 'video' THEN '🎥 Video'
        WHEN 'document' THEN '📎 Document'
        ELSE COALESCE(NEW.content, '')
    END;

    UPDATE public.conversations
    SET
        last_message = v_preview,
        last_message_time = GREATEST(
            COALESCE(last_message_time, NEW.created_at, NOW()),
            COALESCE(NEW.created_at, NOW())
        ),
        updated_at = NOW()
    WHERE id = NEW.conversation_id;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_messages_sync_preview ON public.messages;
CREATE TRIGGER trg_messages_sync_preview
AFTER INSERT ON public.messages
FOR EACH ROW
EXECUTE FUNCTION public.trg_messages_sync_conversation_preview();

-- ------------------------------------------------------------------------------
-- 4. UPGRADE CONTACTS DIRECTORY & DIRECT CONVERSATION RPC FOR PARENTS
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_messageable_contacts()
RETURNS TABLE (
    id UUID,
    full_name TEXT,
    email TEXT,
    role TEXT,
    avatar_url TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_role TEXT;
    v_email TEXT;
BEGIN
    IF NOT public.is_active_user() THEN
        RETURN;
    END IF;

    SELECT p.role::text, LOWER(TRIM(COALESCE(p.email, '')))
    INTO v_role, v_email
    FROM public.profiles p
    WHERE p.id = auth.uid();

    IF v_role IN ('superadmin', 'admin') THEN
        RETURN QUERY
        SELECT
            p.id,
            COALESCE(NULLIF(TRIM(p.full_name), ''), p.email, 'User')::TEXT AS full_name,
            COALESCE(p.email, '')::TEXT AS email,
            p.role::text AS role,
            p.avatar_url::TEXT AS avatar_url
        FROM public.profiles p
        WHERE p.id <> auth.uid()
          AND COALESCE(p.is_suspended, FALSE) = FALSE
        ORDER BY
            CASE
                WHEN LOWER(COALESCE(p.full_name, '')) LIKE '%challenger%'
                  OR LOWER(COALESCE(p.full_name, '')) LIKE 'test%' THEN 2
                ELSE 1
            END,
            CASE p.role::text
                WHEN 'superadmin' THEN 1
                WHEN 'admin' THEN 2
                WHEN 'teacher' THEN 3
                ELSE 4
            END,
            LOWER(COALESCE(p.full_name, p.email, ''));
        RETURN;
    END IF;

    IF v_role = 'teacher' THEN
        RETURN QUERY
        SELECT
            p.id,
            COALESCE(NULLIF(TRIM(p.full_name), ''), p.email, 'User')::TEXT AS full_name,
            COALESCE(p.email, '')::TEXT AS email,
            p.role::text AS role,
            p.avatar_url::TEXT AS avatar_url
        FROM public.profiles p
        WHERE p.id <> auth.uid()
          AND COALESCE(p.is_suspended, FALSE) = FALSE
          AND (
              p.role::text IN ('superadmin', 'admin', 'teacher')
              OR (
                  p.role::text = 'parent'
                  AND (
                      EXISTS (
                          SELECT 1
                          FROM public.parent_students ps
                          WHERE ps.parent_id = p.id
                            AND public.teaches_student(ps.student_id)
                      )
                      OR EXISTS (
                          SELECT 1
                          FROM public.students s
                          LEFT JOIN public.halaqahs h ON h.id = s.halaqah_id
                          LEFT JOIN public.profiles me ON me.id = auth.uid()
                          WHERE (
                              s.parent_id = p.id
                              OR (
                                  NULLIF(TRIM(COALESCE(p.email, '')), '') IS NOT NULL
                                  AND LOWER(TRIM(COALESCE(s.parent_email, ''))) = LOWER(TRIM(p.email))
                              )
                          )
                            AND (
                                h.teacher_id = auth.uid()
                                OR (me.halaqah_id IS NOT NULL AND s.halaqah_id = me.halaqah_id)
                                OR (
                                    NULLIF(TRIM(COALESCE(s.halaqah_name, '')), '') IS NOT NULL
                                    AND (
                                        LOWER(TRIM(COALESCE(h.name, ''))) = LOWER(TRIM(s.halaqah_name))
                                        OR LOWER(TRIM(COALESCE(me.halaqah_name, ''))) = LOWER(TRIM(s.halaqah_name))
                                    )
                                )
                            )
                      )
                  )
              )
          )
        ORDER BY
            CASE
                WHEN LOWER(COALESCE(p.full_name, '')) LIKE '%challenger%'
                  OR LOWER(COALESCE(p.full_name, '')) LIKE 'test%' THEN 2
                ELSE 1
            END,
            CASE p.role::text
                WHEN 'superadmin' THEN 1
                WHEN 'admin' THEN 2
                WHEN 'teacher' THEN 3
                ELSE 4
            END,
            LOWER(COALESCE(p.full_name, p.email, ''));
        RETURN;
    END IF;

    -- Parents (and fallback active role): all active admins/superadmins + teachers of their children
    RETURN QUERY
    SELECT
        p.id,
        COALESCE(NULLIF(TRIM(p.full_name), ''), p.email, 'User')::TEXT AS full_name,
        COALESCE(p.email, '')::TEXT AS email,
        p.role::text AS role,
        p.avatar_url::TEXT AS avatar_url
    FROM public.profiles p
    WHERE p.id <> auth.uid()
      AND COALESCE(p.is_suspended, FALSE) = FALSE
      AND (
          p.role::text IN ('superadmin', 'admin')
          OR (
              p.role::text = 'teacher'
              AND EXISTS (
                  SELECT 1
                  FROM public.students s
                  LEFT JOIN public.parent_students ps
                    ON ps.student_id = s.id AND ps.parent_id = auth.uid()
                  LEFT JOIN public.halaqahs h
                    ON h.id = s.halaqah_id
                    OR (
                        s.halaqah_id IS NULL
                        AND NULLIF(TRIM(COALESCE(s.halaqah_name, '')), '') IS NOT NULL
                        AND LOWER(TRIM(h.name)) = LOWER(TRIM(s.halaqah_name))
                    )
                  WHERE (
                      ps.parent_id = auth.uid()
                      OR s.parent_id = auth.uid()
                      OR (
                          v_email <> ''
                          AND LOWER(TRIM(COALESCE(s.parent_email, ''))) = v_email
                      )
                  )
                    AND (
                        h.teacher_id = p.id
                        OR (p.halaqah_id IS NOT NULL AND p.halaqah_id = s.halaqah_id)
                        OR (
                            NULLIF(TRIM(COALESCE(s.halaqah_name, '')), '') IS NOT NULL
                            AND LOWER(TRIM(COALESCE(p.halaqah_name, ''))) = LOWER(TRIM(s.halaqah_name))
                        )
                    )
              )
          )
      )
    ORDER BY
        CASE
            WHEN LOWER(COALESCE(p.full_name, '')) LIKE '%challenger%'
              OR LOWER(COALESCE(p.full_name, '')) LIKE 'test%' THEN 2
            ELSE 1
        END,
        CASE p.role::text
            WHEN 'superadmin' THEN 1
            WHEN 'admin' THEN 2
            WHEN 'teacher' THEN 3
            ELSE 4
        END,
        LOWER(COALESCE(p.full_name, p.email, ''));
END;
$$;

REVOKE ALL ON FUNCTION public.get_messageable_contacts() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_messageable_contacts() TO authenticated;

CREATE OR REPLACE FUNCTION public.create_direct_conversation(
    p_other_user_id UUID,
    p_title TEXT DEFAULT NULL,
    p_halaqah_id UUID DEFAULT NULL,
    p_group_type TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_caller RECORD;
    v_other RECORD;
    v_existing RECORD;
    v_conv RECORD;
    v_allowed BOOLEAN := FALSE;
    v_group_type TEXT;
    v_title TEXT;
    v_halaqah_id UUID := NULL;
    v_caller_name TEXT;
    v_other_name TEXT;
    v_caller_email TEXT;
BEGIN
    IF NOT public.is_active_user() THEN
        RETURN jsonb_build_object('success', false, 'message', 'Active authenticated session required.');
    END IF;

    IF p_other_user_id IS NULL OR p_other_user_id = auth.uid() THEN
        RETURN jsonb_build_object('success', false, 'message', 'Valid recipient user is required.');
    END IF;

    SELECT id, role, full_name, email, is_suspended INTO v_caller
    FROM public.profiles
    WHERE id = auth.uid();

    SELECT id, role, full_name, email, is_suspended, halaqah_id, halaqah_name INTO v_other
    FROM public.profiles
    WHERE id = p_other_user_id;

    IF NOT FOUND OR COALESCE(v_other.is_suspended, FALSE) = TRUE THEN
        RETURN jsonb_build_object('success', false, 'message', 'Recipient account is unavailable.');
    END IF;

    v_caller_email := LOWER(TRIM(COALESCE(v_caller.email, '')));

    -- Admins/superadmins can always talk to anyone, and anyone can always talk to admins/superadmins
    IF v_caller.role::text IN ('superadmin', 'admin')
       OR v_other.role::text IN ('superadmin', 'admin') THEN
        v_allowed := TRUE;
    ELSIF v_caller.role::text = 'parent' AND v_other.role::text = 'teacher' THEN
        v_allowed := EXISTS (
            SELECT 1
            FROM public.students s
            LEFT JOIN public.parent_students ps
              ON ps.student_id = s.id AND ps.parent_id = auth.uid()
            LEFT JOIN public.halaqahs h
              ON h.id = s.halaqah_id
              OR (
                  s.halaqah_id IS NULL
                  AND NULLIF(TRIM(COALESCE(s.halaqah_name, '')), '') IS NOT NULL
                  AND LOWER(TRIM(h.name)) = LOWER(TRIM(s.halaqah_name))
              )
            WHERE (
                ps.parent_id = auth.uid()
                OR s.parent_id = auth.uid()
                OR (
                    v_caller_email <> ''
                    AND LOWER(TRIM(COALESCE(s.parent_email, ''))) = v_caller_email
                )
            )
              AND (
                  h.teacher_id = v_other.id
                  OR (v_other.halaqah_id IS NOT NULL AND v_other.halaqah_id = s.halaqah_id)
                  OR (
                      NULLIF(TRIM(COALESCE(s.halaqah_name, '')), '') IS NOT NULL
                      AND LOWER(TRIM(COALESCE(v_other.halaqah_name, ''))) = LOWER(TRIM(s.halaqah_name))
                  )
              )
        );
    END IF;

    IF NOT v_allowed THEN
        v_allowed := EXISTS (
            SELECT 1 FROM public.get_messageable_contacts() mc
            WHERE mc.id = p_other_user_id
        );
    END IF;

    IF NOT v_allowed THEN
        RETURN jsonb_build_object('success', false, 'message', 'You are not authorized to initiate this conversation.');
    END IF;

    IF p_halaqah_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM public.halaqahs WHERE id = p_halaqah_id
    ) THEN
        v_halaqah_id := p_halaqah_id;
    END IF;

    v_caller_name := COALESCE(NULLIF(TRIM(v_caller.full_name), ''), v_caller.email, 'User');
    v_other_name := COALESCE(NULLIF(TRIM(v_other.full_name), ''), v_other.email, 'User');

    -- Reuse any existing 1-on-1 conversation (checking both join table and participant_ids)
    SELECT c.* INTO v_existing
    FROM public.conversations c
    WHERE COALESCE(c.is_group, FALSE) = FALSE
      AND (
          (
              EXISTS (
                  SELECT 1 FROM public.conversation_participants cp1
                  WHERE cp1.conversation_id = c.id AND cp1.user_id = auth.uid()
              )
              AND EXISTS (
                  SELECT 1 FROM public.conversation_participants cp2
                  WHERE cp2.conversation_id = c.id AND cp2.user_id = p_other_user_id
              )
              AND (
                  SELECT COUNT(*) FROM public.conversation_participants cp_cnt
                  WHERE cp_cnt.conversation_id = c.id
              ) <= 2
          )
          OR (
              auth.uid()::text = ANY(COALESCE(c.participant_ids, '{}'))
              AND p_other_user_id::text = ANY(COALESCE(c.participant_ids, '{}'))
              AND COALESCE(array_length(c.participant_ids, 1), 0) <= 2
          )
      )
    ORDER BY c.last_message_time DESC NULLS LAST, c.created_at DESC
    LIMIT 1;

    IF FOUND THEN
        INSERT INTO public.conversation_participants (conversation_id, user_id)
        VALUES (v_existing.id, auth.uid()), (v_existing.id, p_other_user_id)
        ON CONFLICT (conversation_id, user_id) DO NOTHING;

        IF COALESCE(v_existing.participant_ids, '{}') IS DISTINCT FROM ARRAY[auth.uid()::text, p_other_user_id::text]
           OR COALESCE(v_existing.participant_names, '{}') IS DISTINCT FROM ARRAY[v_caller_name, v_other_name]
           OR COALESCE(NULLIF(TRIM(v_existing.title), ''), '') = '' THEN
            UPDATE public.conversations
            SET
                participant_ids = ARRAY[auth.uid()::text, p_other_user_id::text],
                participant_names = ARRAY[v_caller_name, v_other_name],
                title = CASE
                    WHEN COALESCE(NULLIF(TRIM(v_existing.title), ''), '') = ''
                      OR LOWER(v_existing.title) LIKE '%challenger%'
                      OR v_existing.title IN ('Center Director', 'Admin Director', 'Direct Chat')
                    THEN v_other_name
                    ELSE v_existing.title
                END
            WHERE id = v_existing.id
            RETURNING * INTO v_existing;
        END IF;

        RETURN jsonb_build_object(
            'success', true,
            'conversation', to_jsonb(v_existing)
        );
    END IF;

    v_group_type := COALESCE(
        NULLIF(TRIM(COALESCE(p_group_type, '')), ''),
        CASE
            WHEN v_caller.role::text IN ('admin', 'superadmin')
              OR v_other.role::text IN ('admin', 'superadmin') THEN 'direct_admin'
            ELSE 'direct_teacher'
        END
    );
    v_title := COALESCE(
        NULLIF(TRIM(COALESCE(p_title, '')), ''),
        v_other_name
    );

    INSERT INTO public.conversations (
        title,
        is_group,
        participant_ids,
        participant_names,
        group_type,
        halaqah_id,
        last_message_time
    )
    VALUES (
        v_title,
        FALSE,
        ARRAY[auth.uid()::text, p_other_user_id::text],
        ARRAY[v_caller_name, v_other_name],
        v_group_type,
        v_halaqah_id,
        NOW()
    )
    RETURNING * INTO v_conv;

    INSERT INTO public.conversation_participants (conversation_id, user_id)
    VALUES (v_conv.id, auth.uid()), (v_conv.id, p_other_user_id)
    ON CONFLICT (conversation_id, user_id) DO NOTHING;

    RETURN jsonb_build_object(
        'success', true,
        'conversation', to_jsonb(v_conv)
    );
END;
$$;

REVOKE ALL ON FUNCTION public.create_direct_conversation(UUID, TEXT, UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_direct_conversation(UUID, TEXT, UUID, TEXT) TO authenticated;
