-- ===== Users, Locks & Activity (run once in Supabase SQL Editor) =====
alter table profiles add column if not exists email text;
alter table profiles add column if not exists name text;
alter table profiles add column if not exists locked boolean not null default false;
alter table profiles add column if not exists perms jsonb not null default '{}'::jsonb;
update profiles p set email=u.email from auth.users u where u.id=p.id;

create or replace function is_staff() returns boolean language sql security definer set search_path=public stable as
$$ select exists(select 1 from profiles where id=auth.uid() and not locked) $$;
create or replace function is_admin() returns boolean language sql security definer set search_path=public stable as
$$ select exists(select 1 from profiles where id=auth.uid() and role='admin' and not locked) $$;
create or replace function has_perm(p text) returns boolean language sql security definer set search_path=public stable as
$$ select exists(select 1 from profiles where id=auth.uid() and not locked
   and (role='admin' or coalesce((perms->>p)::boolean,true))) $$;

drop policy if exists "admin read all profiles" on profiles;
drop policy if exists "admin update profiles" on profiles;
drop policy if exists "admin delete profiles" on profiles;
create policy "admin read all profiles" on profiles for select using (is_admin());
create policy "admin update profiles" on profiles for update using (is_admin()) with check (is_admin());
create policy "admin delete profiles" on profiles for delete using (is_admin());

drop policy if exists "staff add" on students;  drop policy if exists "staff edit" on students;
drop policy if exists "staff add" on payments;  drop policy if exists "staff add" on promotions;
create policy "staff add"  on students for insert with check (has_perm('students'));
create policy "staff edit" on students for update using (has_perm('students') or has_perm('promo'))
                                                with check (has_perm('students') or has_perm('promo'));
create policy "staff add"  on payments for insert with check (has_perm('pay'));
create policy "staff add"  on promotions for insert with check (has_perm('promo'));

create table if not exists activity_log(
  id bigint generated always as identity primary key,
  user_id uuid, email text, action text, detail text,
  created_at timestamptz default now());
alter table activity_log enable row level security;
drop policy if exists "admin read log" on activity_log;
drop policy if exists "own login log" on activity_log;
create policy "admin read log" on activity_log for select using (is_admin());
create policy "own login log" on activity_log for insert
  with check (user_id=auth.uid() and action='login' and is_staff());

create or replace function log_activity() returns trigger language plpgsql security definer set search_path=public as $$
declare r jsonb; d text; e text;
begin
  r := case when TG_OP='DELETE' then to_jsonb(old) else to_jsonb(new) end;
  d := case TG_TABLE_NAME
    when 'students' then coalesce(r->>'reg','')||' '||coalesce(r->>'name','')
    when 'payments' then coalesce(r->>'rno','')||' Rs.'||coalesce(r->>'amount','')
    when 'promotions' then 'student #'||coalesce(r->>'student_id','')||' '||coalesce(r->>'from_year','')||' to '||coalesce(r->>'to_year','')
    when 'agents' then coalesce(r->>'name','')
    when 'commission_payments' then 'student #'||coalesce(r->>'student_id','')||' Rs.'||coalesce(r->>'amount','')
    when 'deals' then 'student #'||coalesce(r->>'student_id','')
    else coalesce(r->>'id','') end;
  select email into e from profiles where id=auth.uid();
  insert into activity_log(user_id,email,action,detail) values(auth.uid(),e,lower(TG_OP)||' '||TG_TABLE_NAME,d);
  return case when TG_OP='DELETE' then old else new end;
end $$;

do $$ declare t text; begin
  foreach t in array array['students','payments','promotions','agents','deals','commission_payments'] loop
    execute format('drop trigger if exists trg_log on %I',t);
    execute format('create trigger trg_log after insert or update or delete on %I for each row execute function log_activity()',t);
  end loop; end $$;

-- new logins created in Supabase arrive LOCKED until the admin unlocks them
create or replace function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into profiles(id,email,role,locked) values(new.id,new.email,'clerk',true) on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();
insert into profiles(id,email,role,locked) select id,email,'clerk',true from auth.users on conflict (id) do nothing;
