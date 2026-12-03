-- ============================================================
-- MIGRASI FITUR TABUNGAN (CELENGAN TARGET) — PAYOCATET
-- Jalankan skrip ini di Supabase Dashboard -> SQL Editor
-- Aman dijalankan ulang (idempoten).
-- ============================================================

-- 1. TABEL TARGET TABUNGAN (CELENGAN)
CREATE TABLE IF NOT EXISTS public.savings_goals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(trim(name)) BETWEEN 1 AND 40),
  target_amount BIGINT NOT NULL CHECK (target_amount > 0),
  current_amount BIGINT NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
  icon_key TEXT NOT NULL DEFAULT 'savings',
  color_hex TEXT NOT NULL DEFAULT '#10B981' CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$'),
  deadline DATE NULL,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. TABEL RIWAYAT SETOR & TARIK TABUNGAN
CREATE TABLE IF NOT EXISTS public.savings_entries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  goal_id UUID NOT NULL REFERENCES public.savings_goals(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN ('deposit', 'withdraw')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  note TEXT NOT NULL DEFAULT '' CHECK (char_length(note) <= 60),
  date DATE NOT NULL DEFAULT CURRENT_DATE,
  linked_transaction_id UUID NULL REFERENCES public.transactions(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. INDEX PERFORMA
CREATE INDEX IF NOT EXISTS idx_savings_goals_user_status
  ON public.savings_goals (user_id, is_completed, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_savings_entries_goal_date
  ON public.savings_entries (user_id, goal_id, date DESC, created_at DESC);

-- 4. ROW LEVEL SECURITY (RLS) PER AKUN
ALTER TABLE public.savings_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.savings_entries ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "savings_goals_own_all" ON public.savings_goals;
CREATE POLICY "savings_goals_own_all" ON public.savings_goals
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "savings_entries_own_all" ON public.savings_entries;
CREATE POLICY "savings_entries_own_all" ON public.savings_entries
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- 5. RPC ATOMIK: SETOR / TARIK TABUNGAN (ANTI RACE-CONDITION & SALDO NEGATIF)
CREATE OR REPLACE FUNCTION public.record_savings_entry(
  p_goal_id UUID,
  p_type TEXT,
  p_amount BIGINT,
  p_note TEXT DEFAULT '',
  p_date DATE DEFAULT CURRENT_DATE,
  p_linked_transaction_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_goal public.savings_goals%ROWTYPE;
  v_new_amount BIGINT;
  v_completed BOOLEAN;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Pengguna belum login';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Nominal harus lebih dari Rp 0';
  END IF;

  IF p_type NOT IN ('deposit', 'withdraw') THEN
    RAISE EXCEPTION 'Jenis mutasi tabungan tidak valid';
  END IF;

  SELECT *
  INTO v_goal
  FROM public.savings_goals
  WHERE id = p_goal_id
    AND user_id = v_uid
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target tabungan tidak ditemukan';
  END IF;

  IF p_type = 'withdraw' AND v_goal.current_amount < p_amount THEN
    RAISE EXCEPTION 'Saldo tabungan tidak mencukupi untuk penarikan ini';
  END IF;

  v_new_amount := CASE
    WHEN p_type = 'deposit' THEN v_goal.current_amount + p_amount
    ELSE v_goal.current_amount - p_amount
  END;

  v_completed := v_new_amount >= v_goal.target_amount;

  INSERT INTO public.savings_entries (
    user_id, goal_id, type, amount, note, date, linked_transaction_id
  )
  VALUES (
    v_uid,
    p_goal_id,
    p_type,
    p_amount,
    COALESCE(left(trim(p_note), 60), ''),
    COALESCE(p_date, CURRENT_DATE),
    p_linked_transaction_id
  );

  UPDATE public.savings_goals
  SET current_amount = v_new_amount,
      is_completed = v_completed,
      updated_at = now()
  WHERE id = p_goal_id
    AND user_id = v_uid
  RETURNING * INTO v_goal;

  RETURN to_jsonb(v_goal);
END;
$$;
