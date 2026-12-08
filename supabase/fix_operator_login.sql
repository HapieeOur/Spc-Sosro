-- ==============================================================================
-- PERBAIKAN LOGIN OPERATOR (KONFIRMASI EMAIL & RLS PROFILES)
-- Jalankan skrip ini sekali di Supabase Dashboard -> SQL Editor jika ada akun
-- operator lama yang sudah di-ACC tetapi masih gagal login ("Email not confirmed"
-- atau profil tidak terbaca oleh operator).
-- ==============================================================================

-- 1. Konfirmasi email otomatis di auth.users untuk semua akun yang sudah aktif
UPDATE auth.users u
SET email_confirmed_at = COALESCE(u.email_confirmed_at, now())
FROM public.profiles p
WHERE p.id = u.id
  AND p.is_active = true
  AND u.email_confirmed_at IS NULL;

-- 2. Pastikan setiap pengguna yang login dapat membaca baris profilnya sendiri
DROP POLICY IF EXISTS "Users can read own profile" ON public.profiles;
CREATE POLICY "Users can read own profile"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

-- 3. Perbarui RPC admin_set_user_status agar saat Admin ACC (p_is_active = true),
--    email_confirmed_at di auth.users juga otomatis terkonfirmasi
CREATE OR REPLACE FUNCTION public.admin_set_user_status(
  p_user_id uuid,
  p_is_active boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin' AND is_active = true
  ) THEN
    RAISE EXCEPTION 'Akses ditolak: Hanya administrator yang dapat mengubah status pengguna.'
      USING ERRCODE = 'SPC02';
  END IF;

  UPDATE public.profiles
  SET is_active = p_is_active,
      updated_at = now()
  WHERE id = p_user_id;

  IF p_is_active THEN
    UPDATE auth.users
    SET email_confirmed_at = COALESCE(email_confirmed_at, now())
    WHERE id = p_user_id;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_set_user_status(uuid, boolean) TO authenticated;
