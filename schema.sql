-- ============================================================
-- META ADS DASHBOARD — SUPABASE SCHEMA v2
-- Paste di: Supabase > SQL Editor > New Query > Run
-- ============================================================

-- 1. Profiles table
CREATE TABLE IF NOT EXISTS public.profiles (
  id          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name   TEXT NOT NULL,
  brand_name  TEXT,
  email       TEXT NOT NULL,
  role        TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('admin','client')),
  is_approved BOOLEAN NOT NULL DEFAULT false,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Campaigns table
CREATE TABLE IF NOT EXISTS public.campaigns (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id       UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  requestor_name  TEXT NOT NULL,
  brand_name      TEXT NOT NULL,
  campaign_name   TEXT NOT NULL,
  creative_type   TEXT NOT NULL CHECK (creative_type IN ('existing_ig','static','carousel','video')),
  ig_link         TEXT,
  drive_link      TEXT,
  target_audience TEXT NOT NULL,
  period_start    DATE NOT NULL,
  period_end      DATE NOT NULL,
  notes           TEXT,
  status          TEXT NOT NULL DEFAULT 'requested'
                  CHECK (status IN ('requested','review','setup','ongoing','reporting','delivered')),
  admin_notes     TEXT,
  report_file_url TEXT,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- 3. RLS
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.campaigns ENABLE ROW LEVEL SECURITY;

-- profiles policies
CREATE POLICY "own_profile_select" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "own_profile_update" ON public.profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "admin_profile_all" ON public.profiles FOR ALL
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin'));

-- campaigns policies
CREATE POLICY "client_own_campaigns_select" ON public.campaigns FOR SELECT USING (auth.uid() = client_id);
CREATE POLICY "client_insert_campaign" ON public.campaigns FOR INSERT
  WITH CHECK (auth.uid() = client_id AND
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_approved = true));
CREATE POLICY "admin_campaigns_all" ON public.campaigns FOR ALL
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin'));

-- 4. updated_at trigger
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER campaigns_updated_at
  BEFORE UPDATE ON public.campaigns
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ============================================================
-- SETELAH DEPLOY & DAFTAR, JALANKAN QUERY INI:
-- Ganti email dengan email admin lo
-- ============================================================
-- UPDATE public.profiles
-- SET role = 'admin', is_approved = true
-- WHERE email = 'EMAIL_ADMIN_LO@gmail.com';
