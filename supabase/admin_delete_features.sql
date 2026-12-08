-- ==============================================================================
-- FITUR HAPUS PRODUK & HAPUS AKUN (ADMIN)
-- Jalankan skrip ini sekali di Supabase Dashboard -> SQL Editor.
-- Aman dijalankan berulang kali (CREATE OR REPLACE).
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. Hapus produk permanen
--    Jika produk sudah dipakai di stock_transaction_details, PostgreSQL akan
--    menolak karena foreign key. Aplikasi akan menampilkan pesan agar produk
--    dinonaktifkan saja.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_delete_product(p_product_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
      AND is_active = true
  ) THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin aktif yang dapat menghapus produk.'
      USING ERRCODE = 'SPC02';
  END IF;

  DELETE FROM public.stock_opening_balances WHERE product_id = p_product_id;
  DELETE FROM public.products WHERE id = p_product_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_product(uuid) TO authenticated;

-- ------------------------------------------------------------------------------
-- 2. Hapus akun pengguna permanen
--    Menghapus auth.users sekaligus profil. Jika akun masih terhubung ke
--    transaksi dengan foreign key RESTRICT, penghapusan akan ditolak dan admin
--    dapat memakai tombol nonaktifkan sebagai gantinya.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_delete_user(p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
      AND is_active = true
  ) THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin aktif yang dapat menghapus akun.'
      USING ERRCODE = 'SPC02';
  END IF;

  IF p_user_id = auth.uid() THEN
    RAISE EXCEPTION 'Anda tidak dapat menghapus akun yang sedang digunakan.'
      USING ERRCODE = 'SPC04';
  END IF;

  DELETE FROM auth.users WHERE id = p_user_id;
  DELETE FROM public.profiles WHERE id = p_user_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_user(uuid) TO authenticated;

-- ------------------------------------------------------------------------------
-- 3. Hapus riwayat transaksi permanen
--    Menghapus detail, koreksi terkait, lalu header transaksi.
--    Stok akan otomatis dihitung ulang tanpa transaksi ini.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_delete_transaction(p_transaction_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
      AND is_active = true
  ) THEN
    RAISE EXCEPTION 'Akses ditolak: hanya admin aktif yang dapat menghapus riwayat transaksi.'
      USING ERRCODE = 'SPC02';
  END IF;

  DELETE FROM public.transaction_corrections
  WHERE original_transaction_id = p_transaction_id
     OR corrected_transaction_id = p_transaction_id;

  DELETE FROM public.stock_transaction_details
  WHERE transaction_id = p_transaction_id;

  UPDATE public.stock_transactions
  SET correction_of_id = NULL
  WHERE correction_of_id = p_transaction_id;

  DELETE FROM public.stock_transactions
  WHERE id = p_transaction_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_transaction(uuid) TO authenticated;
