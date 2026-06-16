-- ABHAYA PERSONAL SAFETY APPLICATION DATABASE SCHEMA
-- This script creates the core tables, automatic profile synchronization,
-- and Row Level Security (RLS) policies to protect user privacy.-- ==========================================
-- 1. TABLES DEFINITIONS
-- ==========================================

-- User Profiles Table
-- Linked directly to Supabase Authentication
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  phone_number text unique,
  full_name text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Trusted Guardians (Safety Circle) Table
create table if not exists public.guardians (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  name text not null,
  phone_number text not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  unique (user_id, phone_number)
);

-- Emergency Alerts Table
create table if not exists public.alerts (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  status text default 'active' check (status in ('active', 'resolved')) not null,
  started_at timestamp with time zone default timezone('utc'::text, now()) not null,
  ended_at timestamp with time zone
);

-- Telemetry Location Logs Table
create table if not exists public.telemetry_logs (
  id uuid default gen_random_uuid() primary key,
  alert_id uuid references public.alerts(id) on delete cascade not null,
  latitude double precision not null,
  longitude double precision not null,
  accuracy double precision,
  recorded_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- ==========================================
-- 2. AUTOMATIC USER SYNC FUNCTION
-- ==========================================

-- Function to handle new user insertion from auth.users to public.profiles
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, phone_number, full_name)
  values (
    new.id,
    new.phone,
    new.raw_user_meta_data->>'full_name'
  );
  return new;
end;
$$ language plpgsql security definer;

-- Trigger execution
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ==========================================
-- 3. SECURITY POLICIES (ROW LEVEL SECURITY)
-- ==========================================

-- Enable Row Level Security (RLS) on all tables
alter table public.profiles enable row level security;
alter table public.guardians enable row level security;
alter table public.alerts enable row level security;
alter table public.telemetry_logs enable row level security;

-- --- A. PROFILES POLICIES ---
drop policy if exists "Users can view own profile" on public.profiles;
create policy "Users can view own profile" 
  on public.profiles for select 
  using (auth.uid() = id);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile" 
  on public.profiles for update 
  using (auth.uid() = id);

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile" 
  on public.profiles for insert 
  with check (auth.uid() = id);

-- --- B. GUARDIANS POLICIES ---
drop policy if exists "Users can view own guardians" on public.guardians;
create policy "Users can view own guardians" 
  on public.guardians for select 
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own guardians" on public.guardians;
create policy "Users can insert own guardians" 
  on public.guardians for insert 
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own guardians" on public.guardians;
create policy "Users can update own guardians" 
  on public.guardians for update 
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own guardians" on public.guardians;
create policy "Users can delete own guardians" 
  on public.guardians for delete 
  using (auth.uid() = user_id);

-- --- C. ALERTS POLICIES ---
drop policy if exists "Users can view own alerts" on public.alerts;
create policy "Users can view own alerts" 
  on public.alerts for select 
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own alerts" on public.alerts;
create policy "Users can insert own alerts" 
  on public.alerts for insert 
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own alerts" on public.alerts;
create policy "Users can update own alerts" 
  on public.alerts for update 
  using (auth.uid() = user_id);

drop policy if exists "Guardians can view alerts" on public.alerts;
create policy "Guardians can view alerts" 
  on public.alerts for select 
  using (
    exists (
      select 1 from public.guardians g
      join public.profiles p on p.id = auth.uid()
      where g.user_id = alerts.user_id
        and g.phone_number = p.phone_number
    )
  );

-- --- D. TELEMETRY LOGS POLICIES ---
drop policy if exists "Users can insert telemetry" on public.telemetry_logs;
create policy "Users can insert telemetry" 
  on public.telemetry_logs for insert 
  with check (
    exists (
      select 1 from public.alerts a 
      where a.id = telemetry_logs.alert_id 
        and a.user_id = auth.uid()
    )
  );

drop policy if exists "Users can view telemetry" on public.telemetry_logs;
create policy "Users can view telemetry" 
  on public.telemetry_logs for select 
  using (
    exists (
      select 1 from public.alerts a 
      where a.id = telemetry_logs.alert_id 
        and a.user_id = auth.uid()
    )
  );

drop policy if exists "Guardians can view telemetry" on public.telemetry_logs;
create policy "Guardians can view telemetry" 
  on public.telemetry_logs for select 
  using (
    exists (
      select 1 from public.alerts a
      join public.guardians g on g.user_id = a.user_id
      join public.profiles p on p.id = auth.uid()
      where a.id = telemetry_logs.alert_id
        and g.phone_number = p.phone_number
    )
  );

-- ==========================================
-- 4. PROFILE DETAILS & STORAGE BUCKET EXTENSIONS
-- ==========================================

-- Extend user profiles table
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles add column if not exists dob text;
alter table public.profiles add column if not exists blood_group text;
alter table public.profiles add column if not exists gender text;
alter table public.profiles add column if not exists address text;
alter table public.profiles add column if not exists medical_conditions text;

-- Initialize profiles storage bucket
insert into storage.buckets (id, name, public)
values ('profiles', 'profiles', true)
on conflict (id) do nothing;

-- Storage Security Policies
drop policy if exists "Public Access to Profile Images" on storage.objects;
create policy "Public Access to Profile Images"
  on storage.objects for select
  using (bucket_id = 'profiles');

drop policy if exists "Users can upload their own profile image" on storage.objects;
create policy "Users can upload their own profile image"
  on storage.objects for insert
  with check (bucket_id = 'profiles' and auth.uid()::text = (storage.foldername(name))[1]);

drop policy if exists "Users can update their own profile image" on storage.objects;
create policy "Users can update their own profile image"
  on storage.objects for update
  using (bucket_id = 'profiles' and auth.uid()::text = (storage.foldername(name))[1]);

drop policy if exists "Users can delete their own profile image" on storage.objects;
create policy "Users can delete their own profile image"
  on storage.objects for delete
  using (bucket_id = 'profiles' and auth.uid()::text = (storage.foldername(name))[1]);

-- Add is_selected column to trusted guardians table
alter table public.guardians add column if not exists is_selected boolean default false;

-- Add camera recording URL columns to emergency alerts table
alter table public.alerts add column if not exists front_camera_url text;
alter table public.alerts add column if not exists back_camera_url text;

-- Initialize SOS media storage bucket
insert into storage.buckets (id, name, public)
values ('sos_media', 'sos_media', true)
on conflict (id) do nothing;

-- Storage Security Policies for SOS Media
drop policy if exists "Public Access to SOS Media" on storage.objects;
create policy "Public Access to SOS Media"
  on storage.objects for select
  using (bucket_id = 'sos_media');

drop policy if exists "Users can upload SOS Media" on storage.objects;
create policy "Users can upload SOS Media"
  on storage.objects for insert
  with check (bucket_id = 'sos_media');


