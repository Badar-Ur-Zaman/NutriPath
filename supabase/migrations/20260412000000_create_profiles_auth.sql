create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null,
  age integer not null check (age between 1 and 130),
  gender text not null,
  height_cm numeric not null check (height_cm > 0),
  weight_kg numeric not null check (weight_kg > 0),
  activity_level text not null,
  dietary_preference text not null,
  allergies text[] not null default '{}',
  health_conditions text[] not null default '{}',
  goal text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_email_normalized check (email = lower(trim(email)))
);

alter table public.profiles enable row level security;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own
on public.profiles
for select
to authenticated
using (auth.uid() = id);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own
on public.profiles
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_profiles_updated_at on public.profiles;
create trigger set_profiles_updated_at
before update on public.profiles
for each row
execute function public.set_updated_at();

create or replace function public.email_registered(input_email text)
returns boolean
language sql
security definer
set search_path = auth, public
as $$
  select exists (
    select 1
    from auth.users
    where lower(email) = lower(trim(input_email))
  );
$$;

revoke all on function public.email_registered(text) from public;
grant execute on function public.email_registered(text) to anon, authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  metadata jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  allergy_values text[] := '{}';
  condition_values text[] := '{}';
begin
  if jsonb_typeof(metadata->'allergies') = 'array' then
    select coalesce(array_agg(item.value), '{}')
    into allergy_values
    from jsonb_array_elements_text(metadata->'allergies') as item(value);
  end if;

  if jsonb_typeof(metadata->'health_conditions') = 'array' then
    select coalesce(array_agg(item.value), '{}')
    into condition_values
    from jsonb_array_elements_text(metadata->'health_conditions') as item(value);
  end if;

  insert into public.profiles (
    id,
    email,
    name,
    age,
    gender,
    height_cm,
    weight_kg,
    activity_level,
    dietary_preference,
    allergies,
    health_conditions,
    goal
  )
  values (
    new.id,
    lower(trim(new.email)),
    coalesce(nullif(trim(metadata->>'name'), ''), 'Unknown'),
    coalesce(nullif(metadata->>'age', '')::integer, 1),
    coalesce(nullif(trim(metadata->>'gender'), ''), 'Unspecified'),
    coalesce(nullif(metadata->>'height_cm', '')::numeric, 1),
    coalesce(nullif(metadata->>'weight_kg', '')::numeric, 1),
    coalesce(nullif(trim(metadata->>'activity_level'), ''), 'Unspecified'),
    coalesce(nullif(trim(metadata->>'dietary_preference'), ''), 'Unspecified'),
    allergy_values,
    condition_values,
    coalesce(nullif(trim(metadata->>'goal'), ''), 'Unspecified')
  )
  on conflict (id) do update
  set
    email = excluded.email,
    name = excluded.name,
    age = excluded.age,
    gender = excluded.gender,
    height_cm = excluded.height_cm,
    weight_kg = excluded.weight_kg,
    activity_level = excluded.activity_level,
    dietary_preference = excluded.dietary_preference,
    allergies = excluded.allergies,
    health_conditions = excluded.health_conditions,
    goal = excluded.goal;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row
execute function public.handle_new_user();
