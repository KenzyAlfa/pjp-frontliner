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
