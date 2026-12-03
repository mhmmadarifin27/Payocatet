-- ============================================================
-- SKEMA DATABASE SUPABASE — PAYOCATET (PENGELOLA KEUANGAN PRIBADI)
-- Jalankan seluruh skrip ini di Supabase Dashboard -> SQL Editor
-- ============================================================

-- 1. TABEL UTAMA
CREATE TABLE IF NOT EXISTS public.categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(trim(name)) BETWEEN 1 AND 25),
  type TEXT NOT NULL DEFAULT 'expense' CHECK (type IN ('expense', 'income')),
  icon_key TEXT NOT NULL,
  color_hex TEXT NOT NULL CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$'),
  is_archived BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.recurring_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id UUID NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  type TEXT NOT NULL DEFAULT 'expense' CHECK (type IN ('expense', 'income')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  note TEXT NOT NULL DEFAULT '' CHECK (char_length(note) <= 60),
  payment_method TEXT NOT NULL DEFAULT 'Tunai'
    CHECK (payment_method IN ('Tunai', 'QRIS / E-Wallet', 'Transfer')),
  frequency TEXT NOT NULL
    CHECK (frequency IN ('daily', 'weekly', 'monthly', 'yearly')),
  start_date DATE NOT NULL,
  next_run_date DATE NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id UUID NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  recurring_id UUID NULL REFERENCES public.recurring_transactions(id) ON DELETE SET NULL,
  type TEXT NOT NULL DEFAULT 'expense' CHECK (type IN ('expense', 'income')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  note TEXT NOT NULL DEFAULT '' CHECK (char_length(note) <= 60),
  payment_method TEXT NOT NULL DEFAULT 'Tunai'
    CHECK (payment_method IN ('Tunai', 'QRIS / E-Wallet', 'Transfer')),
  date DATE NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.user_settings (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  monthly_budget BIGINT NOT NULL DEFAULT 0 CHECK (monthly_budget >= 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. INDEX PERFORMA & ANTI-DUPLIKAT
CREATE INDEX IF NOT EXISTS idx_categories_user_type_archived
  ON public.categories (user_id, type, is_archived);

CREATE INDEX IF NOT EXISTS idx_transactions_user_date
  ON public.transactions (user_id, date DESC, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_recurring_user_due
  ON public.recurring_transactions (user_id, is_active, next_run_date);

CREATE UNIQUE INDEX IF NOT EXISTS uq_transactions_recurring_date
  ON public.transactions (recurring_id, date)
  WHERE recurring_id IS NOT NULL;

-- 3. ROW LEVEL SECURITY (RLS)
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recurring_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "categories_own_all" ON public.categories;
CREATE POLICY "categories_own_all" ON public.categories
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "recurring_own_all" ON public.recurring_transactions;
CREATE POLICY "recurring_own_all" ON public.recurring_transactions
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "transactions_own_all" ON public.transactions;
CREATE POLICY "transactions_own_all" ON public.transactions
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "user_settings_own_all" ON public.user_settings;
CREATE POLICY "user_settings_own_all" ON public.user_settings
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- 4. AUTO-SEEDING KATEGORI BAWAAN SAAT USER BARU MENDAFTAR
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.user_settings (user_id, monthly_budget)
  VALUES (NEW.id, 0)
  ON CONFLICT (user_id) DO NOTHING;

  INSERT INTO public.categories (user_id, name, type, icon_key, color_hex)
  VALUES
    -- 12 Kategori Pengeluaran
    (NEW.id, 'Makan & Minum', 'expense', 'restaurant', '#EF4444'),
    (NEW.id, 'Ngopi & Jajan', 'expense', 'local_cafe', '#F59E0B'),
    (NEW.id, 'Transportasi', 'expense', 'directions_car', '#3B82F6'),
    (NEW.id, 'Belanja', 'expense', 'shopping_bag', '#EC4899'),
    (NEW.id, 'Tagihan & Pulsa', 'expense', 'receipt_long', '#8B5CF6'),
    (NEW.id, 'Hiburan', 'expense', 'movie', '#10B981'),
    (NEW.id, 'Kesehatan', 'expense', 'medical_services', '#14B8A6'),
    (NEW.id, 'Pendidikan', 'expense', 'emoji:📚', '#4F46E5'),
    (NEW.id, 'Bensin & Parkir', 'expense', 'emoji:⛽', '#F97316'),
    (NEW.id, 'Perawatan Diri', 'expense', 'emoji:🧴', '#EC4899'),
    (NEW.id, 'Sedekah & Hadiah', 'expense', 'emoji:🎁', '#84CC16'),
    (NEW.id, 'Lainnya', 'expense', 'more_horiz', '#64748B'),
    -- 12 Kategori Pemasukan
    (NEW.id, 'Gaji / Uang Saku', 'income', 'payments', '#10B981'),
    (NEW.id, 'Freelance / Usaha', 'income', 'work', '#0EA5E9'),
    (NEW.id, 'Bonus / Hadiah', 'income', 'card_giftcard', '#8B5CF6'),
    (NEW.id, 'Uang Harian', 'income', 'emoji:💵', '#F5B800'),
    (NEW.id, 'Jualan', 'income', 'emoji:🏪', '#F97316'),
    (NEW.id, 'Investasi', 'income', 'emoji:📈', '#14B8A6'),
    (NEW.id, 'Cashback', 'income', 'emoji:🪙', '#3B82F6'),
    (NEW.id, 'Beasiswa', 'income', 'emoji:🎓', '#4F46E5'),
    (NEW.id, 'THR / Angpao', 'income', 'emoji:🧧', '#EF4444'),
    (NEW.id, 'Refund', 'income', 'emoji:🔄', '#0EA5E9'),
    (NEW.id, 'Tabungan Cair', 'income', 'emoji:🏦', '#10B981'),
    (NEW.id, 'Pemasukan Lainnya', 'income', 'savings', '#64748B');

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 5. RPC ATOMIK: TRANSAKSI BERULANG OTOMATIS (ANTI-DUPLIKAT & ANTI DATE-DRIFT)
CREATE OR REPLACE FUNCTION public.advance_recurring_date(
  p_start_date DATE,
  p_current_run DATE,
  p_frequency TEXT
)
RETURNS DATE
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_anchor_day INT := EXTRACT(DAY FROM p_start_date);
  v_next_month_first DATE;
  v_last_day INT;
BEGIN
  IF p_frequency = 'daily' THEN
    RETURN p_current_run + INTERVAL '1 day';
  ELSIF p_frequency = 'weekly' THEN
    RETURN p_current_run + INTERVAL '7 days';
  ELSIF p_frequency = 'monthly' THEN
    v_next_month_first := (date_trunc('month', p_current_run) + INTERVAL '1 month')::DATE;
    v_last_day := EXTRACT(DAY FROM (v_next_month_first + INTERVAL '1 month - 1 day')::DATE);
    RETURN v_next_month_first + (LEAST(v_anchor_day, v_last_day) - 1);
  ELSIF p_frequency = 'yearly' THEN
    v_next_month_first := make_date(
      EXTRACT(YEAR FROM p_current_run)::INT + 1,
      EXTRACT(MONTH FROM p_start_date)::INT,
      1
    );
    v_last_day := EXTRACT(DAY FROM (v_next_month_first + INTERVAL '1 month - 1 day')::DATE);
    RETURN v_next_month_first + (LEAST(v_anchor_day, v_last_day) - 1);
  END IF;
  RETURN p_current_run + INTERVAL '1 month';
END;
$$;

CREATE OR REPLACE FUNCTION public.process_recurring_transactions(p_today DATE)
RETURNS INT
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_rec RECORD;
  v_run_date DATE;
  v_inserted INT := 0;
  v_safety_counter INT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN 0;
  END IF;

  FOR v_rec IN
    SELECT *
    FROM public.recurring_transactions
    WHERE user_id = v_uid
      AND is_active = TRUE
      AND next_run_date <= p_today
    FOR UPDATE
  LOOP
    v_run_date := v_rec.next_run_date;
    v_safety_counter := 0;

    WHILE v_run_date <= p_today AND v_safety_counter < 366 LOOP
      INSERT INTO public.transactions (
        user_id, category_id, recurring_id, type, amount, note, payment_method, date
      )
      VALUES (
        v_uid, v_rec.category_id, v_rec.id, v_rec.type, v_rec.amount, v_rec.note, v_rec.payment_method, v_run_date
      )
      ON CONFLICT (recurring_id, date) WHERE recurring_id IS NOT NULL DO NOTHING;

      IF FOUND THEN
        v_inserted := v_inserted + 1;
      END IF;

      v_run_date := public.advance_recurring_date(v_rec.start_date, v_run_date, v_rec.frequency);
      v_safety_counter := v_safety_counter + 1;
    END LOOP;

    UPDATE public.recurring_transactions
    SET next_run_date = v_run_date
    WHERE id = v_rec.id;
  END LOOP;

  RETURN v_inserted;
END;
$$;

-- 6. FITUR TABUNGAN (CELENGAN TARGET)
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

CREATE INDEX IF NOT EXISTS idx_savings_goals_user_status
  ON public.savings_goals (user_id, is_completed, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_savings_entries_goal_date
  ON public.savings_entries (user_id, goal_id, date DESC, created_at DESC);

ALTER TABLE public.savings_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.savings_entries ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "savings_goals_own_all" ON public.savings_goals;
CREATE POLICY "savings_goals_own_all" ON public.savings_goals
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "savings_entries_own_all" ON public.savings_entries;
CREATE POLICY "savings_entries_own_all" ON public.savings_entries
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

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
