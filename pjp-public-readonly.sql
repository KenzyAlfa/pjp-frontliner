-- Report Rizki publik: tanpa login hanya membaca PJP dan coveran.
-- Tidak ada fungsi simpan/edit publik. Edit tetap lewat login admin
-- dan RPC lama yang memeriksa ID + PIN.
-- Aman dijalankan ulang. Tabel lama tidak diubah.

create or replace function public.pjp_public_coverage()
returns table(representative_name text, store_name text)
language sql
security definer
set search_path = public
as $$
  select c.representative_name, c.store_name
  from public.pjp_coverage c
  order by c.representative_name, c.store_name;
$$;

create or replace function public.pjp_public_list(p_month text)
returns table(
  representative_name text,
  day int,
  shift text,
  store_name text,
  updated_at timestamptz
)
language sql
security definer
set search_path = public
as $$
  select e.representative_name, e.day, e.shift, e.store_name, e.updated_at
  from public.pjp_entries e
  where p_month ~ '^[0-9]{4}-[0-9]{2}$'
    and e.month = p_month
  order by e.representative_name, e.day;
$$;

revoke all on function public.pjp_public_coverage() from public;
revoke all on function public.pjp_public_list(text) from public;
grant execute on function public.pjp_public_coverage() to anon;
grant execute on function public.pjp_public_list(text) to anon;

-- Verifikasi: coveran 27 baris; Desember 2026 sebanyak 279 baris.
select count(*) as coverage_rows
from public.pjp_public_coverage();

select count(*) as december_2026_rows
from public.pjp_public_list('2026-12');
