-- ============================================================
-- PERBAIKAN PJP — jalankan SEKALI di Supabase SQL Editor.
-- Masalah terverifikasi 16 Des 2026 malam:
-- 1) Fungsi pjp_list/pjp_save di server memakai parameter p_pin
--    dan kolom users.active yang tidak ada -> error 42703.
--    Website memanggil p_pin_hash, jadi fungsi lama harus di-drop
--    dulu (signature tipe sama, CREATE OR REPLACE saja gagal
--    karena nama parameter berubah).
-- 2) pjp_entries Desember 2026 hanya 248 baris / 8 Representative,
--    seharusnya 279 / 9. Seed di bawah idempotent
--    (on conflict do nothing) sehingga 31 baris yang hilang
--    terisi tanpa mengubah data yang sudah ada/diinput karyawan.
-- Tabel lama (users dll) tidak diubah. PIN tidak diubah.
-- ============================================================
drop function if exists public.pjp_list(text, text, text);
drop function if exists public.pjp_save(jsonb, text, text, text);
drop function if exists public.pjp_save(text, text, text, jsonb);
drop function if exists public.pjp_coverage_list(text, text);
drop function if exists public.pjp_auth(text, text);

-- ============================================================
-- PJP KARYAWAN ONLINE — Report Rizki (website)
-- Supabase project lama spg-area-west, TABEL TERPISAH BARU.
-- TIDAK mengubah tabel lama (users, login_attempts, avatars):
-- tabel users hanya DIBACA untuk verifikasi ID User + PIN.
-- Cara pakai: Supabase Dashboard > SQL Editor > paste > Run.
-- Aman dijalankan ulang (idempotent). PIN tidak diubah.
-- ============================================================

-- Coveran store per Representative (sumber: data PJP Desember 2026)
create table if not exists public.pjp_coverage (
  representative_name text not null,
  store_name text not null,
  primary key (representative_name, store_name)
);

-- Isi PJP per Representative per bulan per tanggal
create table if not exists public.pjp_entries (
  representative_name text not null,
  month text not null check (month ~ '^[0-9]{4}-[0-9]{2}$'),
  day int not null check (day between 1 and 31),
  shift text not null check (shift in ('Pagi','Middle','Siang','OFF','CUTI','EO','SO','SKD')),
  store_name text not null default '',
  updated_by text not null default '',
  updated_at timestamptz not null default now(),
  primary key (representative_name, month, day)
);

-- Lockout khusus RPC PJP (terpisah dari login_attempts lama)
create table if not exists public.pjp_login_attempts (
  id text primary key,
  fails int not null default 0,
  locked_until timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.pjp_coverage enable row level security;
alter table public.pjp_entries enable row level security;
alter table public.pjp_login_attempts enable row level security;
revoke all on public.pjp_coverage from anon, authenticated;
revoke all on public.pjp_entries from anon, authenticated;
revoke all on public.pjp_login_attempts from anon, authenticated;

-- Seed coveran (27 store, 9 Representative)
insert into public.pjp_coverage (representative_name, store_name) values
  ('JENI DIRA YANA', 'BRASTAGI SUPERMARKET CEMARA'),
  ('JENI DIRA YANA', 'BRASTAGI SUPERMARKET GATSU'),
  ('JENI DIRA YANA', 'BRASTAGI SUPERMARKET TIARA'),
  ('DIAN AGUSTIN', 'AEON BSD CITY'),
  ('DIAN AGUSTIN', 'LOTTE GROSIR CIPUTAT'),
  ('DIAN AGUSTIN', 'HARI HARI BINTARO'),
  ('NANDINA OKTAVIANI', 'THE FOODHALL LIPPO MALL PURI'),
  ('NANDINA OKTAVIANI', 'FARMERS MARKET GREEN SEDAYU MALL'),
  ('NANDINA OKTAVIANI', 'HARI HARI CILEDUG'),
  ('RIRIN YULIYANTI', 'HARI HARI FATMAWATI'),
  ('RIRIN YULIYANTI', 'LOTTE MART KUNINGAN CITY'),
  ('RIRIN YULIYANTI', 'HYPERMART LIPPO MALL KEMANG'),
  ('RISNA YANTI', 'YOGYA SUNDA'),
  ('RISNA YANTI', 'YOGYA MEKARWANGI'),
  ('RISNA YANTI', 'YOGYA SUMBERSARI JUNCTION'),
  ('YULIANA RAHMAN', 'RANCH MARKET PLAZA SENAYAN'),
  ('YULIANA RAHMAN', 'THE FOODHALL PLAZA SENAYAN'),
  ('YULIANA RAHMAN', 'SUPER INDO MAMPANG'),
  ('DWI RINI', 'LOTTE GROSIR MERUYA'),
  ('DWI RINI', 'SUPER INDO CILEDUG'),
  ('DWI RINI', 'THE FOODHALL BINTARO XCHANGE'),
  ('ELITA TRIANA SARI', 'GRANDLUCKY - RADIO DALAM'),
  ('ELITA TRIANA SARI', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE'),
  ('ELITA TRIANA SARI', 'RANCH MARKET PIM 5'),
  ('RISA AMELIA', 'TIP TOP DEPOK'),
  ('RISA AMELIA', 'LOTTE MART GANDARIA CITY'),
  ('RISA AMELIA', 'TIP TOP CIPUTAT')
on conflict do nothing;

-- Seed PJP Desember 2026 yang sudah ada di website (279 jadwal),
-- supaya karyawan bisa lanjut edit dari data yang sama.
insert into public.pjp_entries (representative_name, month, day, shift, store_name, updated_by) values
  ('JENI DIRA YANA', '2026-12', 1, 'Pagi', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 2, 'Pagi', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 3, 'Pagi', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 4, 'Pagi', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 5, 'Pagi', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 6, 'Pagi', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 7, 'OFF', '', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 8, 'Siang', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 9, 'Siang', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 10, 'Siang', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 11, 'Siang', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 12, 'Siang', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 13, 'Siang', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 14, 'OFF', '', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 15, 'Pagi', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 16, 'Pagi', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 17, 'Pagi', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 18, 'Pagi', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 19, 'Pagi', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 20, 'Pagi', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 21, 'OFF', '', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 22, 'Siang', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 23, 'Siang', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 24, 'Siang', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 25, 'Siang', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 26, 'Siang', 'BRASTAGI SUPERMARKET TIARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 27, 'Siang', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 28, 'OFF', '', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 29, 'Pagi', 'BRASTAGI SUPERMARKET CEMARA', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 30, 'Pagi', 'BRASTAGI SUPERMARKET GATSU', 'seed-desember-2026'),
  ('JENI DIRA YANA', '2026-12', 31, 'EO', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 1, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 2, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 3, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 4, 'Middle', 'LOTTE GROSIR CIPUTAT', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 5, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 6, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 7, 'OFF', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 8, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 9, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 10, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 11, 'Middle', 'LOTTE GROSIR CIPUTAT', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 12, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 13, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 14, 'OFF', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 15, 'CUTI', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 16, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 17, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 18, 'Middle', 'LOTTE GROSIR CIPUTAT', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 19, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 20, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 21, 'OFF', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 22, 'EO', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 23, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 24, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 25, 'Middle', 'LOTTE GROSIR CIPUTAT', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 26, 'Middle', 'HARI HARI BINTARO', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 27, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 28, 'OFF', '', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 29, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 30, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('DIAN AGUSTIN', '2026-12', 31, 'Middle', 'AEON BSD CITY', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 1, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 2, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 3, 'Siang', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 4, 'Siang', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 5, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 6, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 7, 'Pagi', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 8, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 9, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 10, 'OFF', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 11, 'CUTI', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 12, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 13, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 14, 'Pagi', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 15, 'OFF', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 16, 'CUTI', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 17, 'Siang', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 18, 'Siang', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 19, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 20, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 21, 'OFF', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 22, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 23, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 24, 'Pagi', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 25, 'Pagi', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 26, 'Middle', 'HARI HARI CILEDUG', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 27, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 28, 'OFF', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 29, 'EO', '', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 30, 'Middle', 'THE FOODHALL LIPPO MALL PURI', 'seed-desember-2026'),
  ('NANDINA OKTAVIANI', '2026-12', 31, 'Siang', 'FARMERS MARKET GREEN SEDAYU MALL', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 1, 'Siang', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 2, 'Siang', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 3, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 4, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 5, 'Siang', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 6, 'Pagi', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 7, 'OFF', '', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 8, 'Siang', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 9, 'Pagi', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 10, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 11, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 12, 'Pagi', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 13, 'Pagi', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 14, 'OFF', '', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 15, 'Siang', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 16, 'Siang', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 17, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 18, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 19, 'Siang', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 20, 'Pagi', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 21, 'OFF', '', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 22, 'Siang', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 23, 'Pagi', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 24, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 25, 'Middle', 'LOTTE MART KUNINGAN CITY', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 26, 'Pagi', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 27, 'Pagi', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 28, 'OFF', '', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 29, 'Siang', 'HARI HARI FATMAWATI', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 30, 'Siang', 'HYPERMART LIPPO MALL KEMANG', 'seed-desember-2026'),
  ('RIRIN YULIYANTI', '2026-12', 31, 'EO', '', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 1, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 2, 'Pagi', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 3, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 4, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 5, 'Pagi', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 6, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 7, 'OFF', '', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 8, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 9, 'Siang', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 10, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 11, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 12, 'Siang', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 13, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 14, 'OFF', '', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 15, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 16, 'Pagi', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 17, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 18, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 19, 'Pagi', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 20, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 21, 'OFF', '', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 22, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 23, 'CUTI', '', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 24, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 25, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 26, 'Siang', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 27, 'Middle', 'YOGYA SUNDA', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 28, 'OFF', '', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 29, 'Middle', 'YOGYA MEKARWANGI', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 30, 'Pagi', 'YOGYA SUMBERSARI JUNCTION', 'seed-desember-2026'),
  ('RISNA YANTI', '2026-12', 31, 'EO', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 1, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 2, 'Middle', 'RANCH MARKET PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 3, 'EO', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 4, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 5, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 6, 'Middle', 'RANCH MARKET PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 7, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 8, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 9, 'Middle', 'RANCH MARKET PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 10, 'OFF', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 11, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 12, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 13, 'Middle', 'RANCH MARKET PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 14, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 15, 'Siang', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 16, 'CUTI', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 17, 'OFF', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 18, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 19, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 20, 'Middle', 'RANCH MARKET PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 21, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 22, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 23, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 24, 'OFF', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 25, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 26, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 27, 'Middle', 'RANCH MARKET PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 28, 'Middle', 'SUPER INDO MAMPANG', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 29, 'Pagi', 'THE FOODHALL PLAZA SENAYAN', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 30, 'CUTI', '', 'seed-desember-2026'),
  ('YULIANA RAHMAN', '2026-12', 31, 'OFF', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 1, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 2, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 3, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 4, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 5, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 6, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 7, 'OFF', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 8, 'EO', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 9, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 10, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 11, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 12, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 13, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 14, 'OFF', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 15, 'CUTI', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 16, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 17, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 18, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 19, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 20, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 21, 'OFF', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 22, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 23, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 24, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 25, 'Middle', 'SUPER INDO CILEDUG', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 26, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 27, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 28, 'OFF', '', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 29, 'Middle', 'THE FOODHALL BINTARO XCHANGE', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 30, 'Middle', 'LOTTE GROSIR MERUYA', 'seed-desember-2026'),
  ('DWI RINI', '2026-12', 31, 'CUTI', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 1, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 2, 'Siang', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 3, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 4, 'Siang', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 5, 'Siang', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 6, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 7, 'Pagi', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 8, 'Pagi', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 9, 'Pagi', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 10, 'OFF', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 11, 'CUTI', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 12, 'Pagi', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 13, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 14, 'Siang', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 15, 'OFF', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 16, 'Siang', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 17, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 18, 'Siang', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 19, 'Siang', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 20, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 21, 'Pagi', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 22, 'OFF', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 23, 'EO', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 24, 'Pagi', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 25, 'Pagi', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 26, 'Pagi', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 27, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 28, 'Siang', 'GRANDLUCKY - RADIO DALAM', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 29, 'OFF', '', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 30, 'Siang', 'PRIMO SUPERMARKET CILANDAK TOWN SQUARE', 'seed-desember-2026'),
  ('ELITA TRIANA SARI', '2026-12', 31, 'Middle', 'RANCH MARKET PIM 5', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 1, 'Siang', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 2, 'OFF', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 3, 'CUTI', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 4, 'Siang', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 5, 'Pagi', 'TIP TOP CIPUTAT', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 6, 'Siang', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 7, 'Siang', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 8, 'Pagi', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 9, 'OFF', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 10, 'EO', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 11, 'Pagi', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 12, 'Siang', 'TIP TOP CIPUTAT', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 13, 'Pagi', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 14, 'CUTI', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 15, 'Siang', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 16, 'OFF', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 17, 'Pagi', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 18, 'Siang', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 19, 'Pagi', 'TIP TOP CIPUTAT', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 20, 'Pagi', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 21, 'Pagi', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 22, 'Pagi', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 23, 'OFF', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 24, 'Siang', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 25, 'Pagi', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 26, 'Siang', 'TIP TOP CIPUTAT', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 27, 'Siang', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 28, 'Siang', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 29, 'Pagi', 'TIP TOP DEPOK', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 30, 'OFF', '', 'seed-desember-2026'),
  ('RISA AMELIA', '2026-12', 31, 'Siang', 'LOTTE MART GANDARIA CITY', 'seed-desember-2026')
on conflict (representative_name, month, day) do nothing;

-- Verifikasi ID+PIN terhadap tabel users lama (read-only) + lockout PJP.
-- Mengembalikan nama & role, atau kosong bila salah/terkunci.
create or replace function public.pjp_auth(p_id text, p_pin_hash text)
returns table(name text, role text)
language plpgsql security definer as $$
#variable_conflict use_column
declare
  v_locked timestamptz;
  v_name text;
  v_role text;
begin
  select la.locked_until into v_locked
  from public.pjp_login_attempts la where la.id = p_id;
  if v_locked is not null and v_locked > now() then
    return;
  end if;
  select u.name, u.role into v_name, v_role
  from public.users u
  where u.id = p_id and u.pin_hash = p_pin_hash;
  if v_name is null then
    insert into public.pjp_login_attempts as la (id, fails, locked_until, updated_at)
    values (p_id, 1, null, now())
    on conflict on constraint pjp_login_attempts_pkey do update set
      fails = la.fails + 1,
      locked_until = case when la.fails + 1 >= 5
                          then now() + interval '15 minutes' else null end,
      updated_at = now();
    return;
  end if;
  delete from public.pjp_login_attempts la where la.id = p_id;
  return query select v_name, v_role;
end;
$$;
revoke all on function public.pjp_auth(text, text) from anon, authenticated;

-- Daftar coveran: admin semua, karyawan hanya coverannya sendiri.
create or replace function public.pjp_coverage_list(p_id text, p_pin_hash text)
returns table(representative_name text, store_name text)
language plpgsql security definer as $$
#variable_conflict use_column
declare
  v_name text; v_role text;
begin
  select a.name, a.role into v_name, v_role from public.pjp_auth(p_id, p_pin_hash) a;
  if v_name is null then raise exception 'ID User atau PIN salah'; end if;
  return query
    select c.representative_name, c.store_name
    from public.pjp_coverage c
    where v_role = 'admin'
       or upper(trim(c.representative_name)) = upper(trim(v_name))
    order by c.representative_name, c.store_name;
end;
$$;
grant execute on function public.pjp_coverage_list(text, text) to anon;

-- Baca PJP satu bulan: admin semua Representative, karyawan hanya dirinya.
create or replace function public.pjp_list(p_id text, p_pin_hash text, p_month text)
returns table(representative_name text, day int, shift text, store_name text, updated_at timestamptz)
language plpgsql security definer as $$
#variable_conflict use_column
declare
  v_name text; v_role text;
begin
  select a.name, a.role into v_name, v_role from public.pjp_auth(p_id, p_pin_hash) a;
  if v_name is null then raise exception 'ID User atau PIN salah'; end if;
  return query
    select e.representative_name, e.day, e.shift, e.store_name, e.updated_at
    from public.pjp_entries e
    where e.month = p_month
      and (v_role = 'admin'
           or upper(trim(e.representative_name)) = upper(trim(v_name)))
    order by e.representative_name, e.day;
end;
$$;
grant execute on function public.pjp_list(text, text, text) to anon;

-- Simpan PJP satu Representative satu bulan.
-- p_entries: jsonb array [{"day":1,"shift":"Pagi","store":"..."}]
-- shift kosong/'-' = hapus tanggal itu. Store wajib dari coveran
-- Representative tersebut untuk shift Pagi/Middle/Siang; shift lain
-- (OFF/CUTI/EO/SO/SKD) store dikosongkan.
create or replace function public.pjp_save(
  p_id text, p_pin_hash text, p_rep text, p_month text, p_entries jsonb)
returns int
language plpgsql security definer as $$
#variable_conflict use_column
declare
  v_name text; v_role text; v_rep text;
  v_item jsonb; v_day int; v_shift text; v_store text; v_saved int := 0;
  v_days int;
begin
  select a.name, a.role into v_name, v_role from public.pjp_auth(p_id, p_pin_hash) a;
  if v_name is null then raise exception 'ID User atau PIN salah'; end if;
  if p_month !~ '^[0-9]{4}-[0-9]{2}$' then raise exception 'Month tidak valid'; end if;
  select distinct c.representative_name into v_rep
  from public.pjp_coverage c
  where upper(trim(c.representative_name)) = upper(trim(p_rep));
  if v_rep is null then raise exception 'Representative tidak ada di coveran'; end if;
  if v_role <> 'admin' and upper(trim(v_rep)) <> upper(trim(v_name)) then
    raise exception 'Karyawan hanya bisa input PJP dirinya sendiri';
  end if;
  v_days := extract(day from (to_date(p_month || '-01', 'YYYY-MM-DD')
                              + interval '1 month - 1 day'))::int;
  for v_item in select * from jsonb_array_elements(coalesce(p_entries, '[]'::jsonb))
  loop
    v_day := (v_item->>'day')::int;
    v_shift := coalesce(v_item->>'shift', '');
    v_store := coalesce(v_item->>'store', '');
    if v_day is null or v_day < 1 or v_day > v_days then
      raise exception 'Tanggal % tidak valid untuk %', v_day, p_month;
    end if;
    if v_shift = '' or v_shift = '-' then
      delete from public.pjp_entries e
      where e.representative_name = v_rep and e.month = p_month and e.day = v_day;
      continue;
    end if;
    if v_shift not in ('Pagi','Middle','Siang','OFF','CUTI','EO','SO','SKD') then
      raise exception 'SHIFT % tidak dikenal', v_shift;
    end if;
    if v_shift in ('Pagi','Middle','Siang') then
      if not exists (select 1 from public.pjp_coverage c
                     where c.representative_name = v_rep
                       and upper(trim(c.store_name)) = upper(trim(v_store))) then
        raise exception 'Store % bukan coveran %', v_store, v_rep;
      end if;
      select c.store_name into v_store from public.pjp_coverage c
      where c.representative_name = v_rep
        and upper(trim(c.store_name)) = upper(trim(v_store));
    else
      v_store := '';
    end if;
    insert into public.pjp_entries as e
      (representative_name, month, day, shift, store_name, updated_by, updated_at)
    values (v_rep, p_month, v_day, v_shift, v_store, p_id, now())
    on conflict (representative_name, month, day) do update set
      shift = excluded.shift, store_name = excluded.store_name,
      updated_by = excluded.updated_by, updated_at = now();
    v_saved := v_saved + 1;
  end loop;
  return v_saved;
end;
$$;
grant execute on function public.pjp_save(text, text, text, text, jsonb) to anon;

-- Uji sesudah Run (harus error 'ID User atau PIN salah', BUKAN error tabel):
-- select * from public.pjp_list('__cek_dummy__', repeat('0', 64), '2026-12');

-- Verifikasi sesudah Run (harus 9 Representative, 279 baris):
select representative_name, count(*) as baris
from public.pjp_entries where month = '2026-12'
group by representative_name order by representative_name;
select count(distinct representative_name) as representative,
       count(*) as total_baris
from public.pjp_entries where month = '2026-12';
select count(*) as coverage_rows from public.pjp_coverage;

-- ============================================================
-- LOCK INPUT PJP — hanya 1 kali per karyawan per bulan,
-- tidak bisa revisi (perintah Rizki 16 Des 2026 21:42 WIB).
-- Jalankan SEKALI di Supabase SQL Editor SETELAH
-- fix-pjp-seed-279.sql selesai. Aman dijalankan ulang.
-- Tabel lama (users dll) tidak diubah. PIN tidak diubah.
--
-- Cara kerja:
-- - Tabel baru pjp_submissions = kunci. Satu baris per
--   (Representative, Month). Save pertama yang berhasil
--   mengklaim kunci itu; save berikutnya untuk Representative
--   + Month yang sama DITOLAK server, termasuk oleh admin.
-- - Data yang sudah ada di pjp_entries saat file ini dijalankan
--   (seed Desember 2026 dan input yang sudah terlanjur masuk)
--   langsung dikunci, jadi tidak bisa direvisi lagi.
-- - Tidak ada RPC unlock/buka kunci. Membuka kunci hanya bisa
--   manual lewat SQL Editor oleh Rizki sendiri.
-- ============================================================

create table if not exists public.pjp_submissions (
  representative_name text not null,
  month text not null check (month ~ '^[0-9]{4}-[0-9]{2}$'),
  submitted_by text not null default '',
  submitted_at timestamptz not null default now(),
  entries_count int not null default 0,
  primary key (representative_name, month)
);

alter table public.pjp_submissions enable row level security;
revoke all on public.pjp_submissions from anon, authenticated;

-- Kunci semua PJP yang sudah ada (seed Desember 2026 dll).
insert into public.pjp_submissions
  (representative_name, month, submitted_by, submitted_at, entries_count)
select e.representative_name, e.month,
       coalesce(min(nullif(e.updated_by, '')), 'seed'),
       coalesce(max(e.updated_at), now()),
       count(*)
from public.pjp_entries e
group by e.representative_name, e.month
on conflict (representative_name, month) do nothing;

-- Status kunci satu bulan: admin semua Representative,
-- karyawan hanya dirinya. Aplikasi memakai ini untuk
-- menampilkan form read-only bila sudah terkunci.
create or replace function public.pjp_lock_status(
  p_id text, p_pin_hash text, p_month text)
returns table(representative_name text, month text,
              submitted_by text, submitted_at timestamptz,
              entries_count int)
language plpgsql security definer as $$
#variable_conflict use_column
declare
  v_name text; v_role text;
begin
  select a.name, a.role into v_name, v_role from public.pjp_auth(p_id, p_pin_hash) a;
  if v_name is null then raise exception 'ID User atau PIN salah'; end if;
  return query
    select s.representative_name, s.month, s.submitted_by,
           s.submitted_at, s.entries_count
    from public.pjp_submissions s
    where s.month = p_month
      and (v_role = 'admin'
           or upper(trim(s.representative_name)) = upper(trim(v_name)))
    order by s.representative_name;
end;
$$;
grant execute on function public.pjp_lock_status(text, text, text) to anon;

-- Simpan PJP satu Representative satu bulan — HANYA SEKALI.
-- Validasi semua entri dulu; kunci diklaim sesudah validasi
-- lolos, jadi save yang gagal validasi tidak mengunci karyawan.
-- Klaim kunci atomik (primary key): dua save bersamaan,
-- hanya satu yang menang, yang lain ditolak.
create or replace function public.pjp_save(
  p_id text, p_pin_hash text, p_rep text, p_month text, p_entries jsonb)
returns int
language plpgsql security definer as $$
#variable_conflict use_column
declare
  v_name text; v_role text; v_rep text;
  v_item jsonb; v_day int; v_shift text; v_store text;
  v_saved int := 0; v_days int; v_claimed text;
begin
  select a.name, a.role into v_name, v_role from public.pjp_auth(p_id, p_pin_hash) a;
  if v_name is null then raise exception 'ID User atau PIN salah'; end if;
  if p_month !~ '^[0-9]{4}-[0-9]{2}$' then raise exception 'Month tidak valid'; end if;
  select distinct c.representative_name into v_rep
  from public.pjp_coverage c
  where upper(trim(c.representative_name)) = upper(trim(p_rep));
  if v_rep is null then raise exception 'Representative tidak ada di coveran'; end if;
  if v_role <> 'admin' and upper(trim(v_rep)) <> upper(trim(v_name)) then
    raise exception 'Karyawan hanya bisa input PJP dirinya sendiri';
  end if;
  if exists (select 1 from public.pjp_submissions s
             where s.representative_name = v_rep and s.month = p_month) then
    raise exception 'PJP % bulan % sudah terkunci: hanya bisa input 1 kali, tidak bisa revisi',
      v_rep, p_month;
  end if;
  v_days := extract(day from (to_date(p_month || '-01', 'YYYY-MM-DD')
                              + interval '1 month - 1 day'))::int;
  -- Pass 1: validasi saja, belum menulis apa pun.
  for v_item in select * from jsonb_array_elements(coalesce(p_entries, '[]'::jsonb))
  loop
    v_day := (v_item->>'day')::int;
    v_shift := coalesce(v_item->>'shift', '');
    v_store := coalesce(v_item->>'store', '');
    if v_day is null or v_day < 1 or v_day > v_days then
      raise exception 'Tanggal % tidak valid untuk %', v_day, p_month;
    end if;
    if v_shift = '' or v_shift = '-' then
      continue;
    end if;
    if v_shift not in ('Pagi','Middle','Siang','OFF','CUTI','EO','SO','SKD') then
      raise exception 'SHIFT % tidak dikenal', v_shift;
    end if;
    if v_shift in ('Pagi','Middle','Siang')
       and not exists (select 1 from public.pjp_coverage c
                       where c.representative_name = v_rep
                         and upper(trim(c.store_name)) = upper(trim(v_store))) then
      raise exception 'Store % bukan coveran %', v_store, v_rep;
    end if;
    v_saved := v_saved + 1;
  end loop;
  if v_saved = 0 then
    raise exception 'PJP kosong: isi minimal satu tanggal sebelum Save';
  end if;
  -- Klaim kunci 1x. Bila baris sudah ada (save lain menang
  -- duluan), v_claimed kosong dan save ini ditolak.
  insert into public.pjp_submissions as s
    (representative_name, month, submitted_by, submitted_at, entries_count)
  values (v_rep, p_month, p_id, now(), v_saved)
  on conflict (representative_name, month) do nothing
  returning s.representative_name into v_claimed;
  if v_claimed is null then
    raise exception 'PJP % bulan % sudah terkunci: hanya bisa input 1 kali, tidak bisa revisi',
      v_rep, p_month;
  end if;
  -- Pass 2: tulis entri. Tanggal '-' tidak menghapus apa pun:
  -- bulan ini input pertama, belum ada data lama yang sah.
  for v_item in select * from jsonb_array_elements(coalesce(p_entries, '[]'::jsonb))
  loop
    v_day := (v_item->>'day')::int;
    v_shift := coalesce(v_item->>'shift', '');
    v_store := coalesce(v_item->>'store', '');
    if v_shift = '' or v_shift = '-' then
      continue;
    end if;
    if v_shift in ('Pagi','Middle','Siang') then
      select c.store_name into v_store from public.pjp_coverage c
      where c.representative_name = v_rep
        and upper(trim(c.store_name)) = upper(trim(v_store));
    else
      v_store := '';
    end if;
    insert into public.pjp_entries as e
      (representative_name, month, day, shift, store_name, updated_by, updated_at)
    values (v_rep, p_month, v_day, v_shift, v_store, p_id, now())
    on conflict (representative_name, month, day) do update set
      shift = excluded.shift, store_name = excluded.store_name,
      updated_by = excluded.updated_by, updated_at = now();
  end loop;
  return v_saved;
end;
$$;
grant execute on function public.pjp_save(text, text, text, text, jsonb) to anon;

-- Verifikasi sesudah Run: daftar kunci yang sudah terpasang
-- (Desember 2026 harus 9 Representative terkunci).
select representative_name, month, submitted_by, entries_count
from public.pjp_submissions order by month, representative_name;
