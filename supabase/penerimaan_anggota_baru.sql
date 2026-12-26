-- Tabel penerimaan anggota baru (formulir publik di Pettalopo-Website/daftar.html)
-- Jalankan sekali di Supabase SQL Editor proyek yang sama dengan aplikasi Pettalopo Mobile.

create table if not exists public.penerimaan_anggota_baru (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  nama_lengkap text not null check (char_length(btrim(nama_lengkap)) between 2 and 120),
  nama_panggilan text not null check (char_length(btrim(nama_panggilan)) between 1 and 60),
  kelas text not null check (char_length(btrim(kelas)) between 1 and 30),
  alamat text not null check (char_length(btrim(alamat)) between 5 and 400),
  asal_smp text not null check (char_length(btrim(asal_smp)) between 2 and 120),
  alasan_masuk text not null check (char_length(btrim(alasan_masuk)) between 5 and 1500),
  pengalaman_pramuka text check (pengalaman_pramuka is null or char_length(pengalaman_pramuka) <= 1500),
  pengalaman_organisasi_lain text check (pengalaman_organisasi_lain is null or char_length(pengalaman_organisasi_lain) <= 1500),
  minat_bakat text not null check (char_length(btrim(minat_bakat)) between 2 and 800),
  status text not null default 'baru' check (status in ('baru', 'diproses', 'diterima', 'ditolak'))
);

alter table public.penerimaan_anggota_baru enable row level security;

-- Pengunjung website (anon) hanya boleh MENGIRIM, tidak boleh membaca, mengubah, atau menghapus.
revoke all on public.penerimaan_anggota_baru from anon, authenticated;
grant insert (nama_lengkap, nama_panggilan, kelas, alamat, asal_smp, alasan_masuk, pengalaman_pramuka, pengalaman_organisasi_lain, minat_bakat)
  on public.penerimaan_anggota_baru to anon, authenticated;
grant select, update on public.penerimaan_anggota_baru to authenticated;

create policy "Pendaftar publik boleh mengirim"
  on public.penerimaan_anggota_baru
  for insert to anon, authenticated
  with check (status = 'baru');

-- Admin, Dewan, dan Pembina aktif boleh melihat dan memproses pendaftar.
create policy "Pengurus aktif membaca pendaftar"
  on public.penerimaan_anggota_baru
  for select to authenticated
  using (exists (
    select 1 from public.member_profiles mp
    where mp.id = (select auth.uid())
      and mp.member_status = 'active'
      and mp.role in ('admin', 'dewan', 'pembina')
  ));

create policy "Pengurus aktif memproses pendaftar"
  on public.penerimaan_anggota_baru
  for update to authenticated
  using (exists (
    select 1 from public.member_profiles mp
    where mp.id = (select auth.uid())
      and mp.member_status = 'active'
      and mp.role in ('admin', 'dewan', 'pembina')
  ))
  with check (status in ('baru', 'diproses', 'diterima', 'ditolak'));

create index if not exists penerimaan_anggota_baru_created_at_idx
  on public.penerimaan_anggota_baru (created_at desc);
