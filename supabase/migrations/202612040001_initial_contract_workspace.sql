-- Shared authenticated workspace used by the existing Kontrak Mitra A app.
-- This migration is additive and does not alter or replace DOCX files.
begin;

create table if not exists public.app_settings (
  id smallint primary key default 1 check (id = 1),
  first_party jsonb not null default '{}'::jsonb,
  fixed_penalties jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

create table if not exists public.contract_templates (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  file_path text not null unique check (length(trim(file_path)) > 0),
  mode text not null check (mode in ('dynamic', 'legacy')),
  custom_tags jsonb not null default '[]'::jsonb check (jsonb_typeof(custom_tags) = 'array'),
  is_active boolean not null default false,
  uploaded_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create unique index if not exists contract_templates_one_active_idx
  on public.contract_templates (is_active) where is_active;
create index if not exists contract_templates_created_at_idx
  on public.contract_templates (created_at desc);

create table if not exists public.contract_history (
  id uuid primary key default gen_random_uuid(),
  template_id uuid references public.contract_templates(id) on delete set null,
  agreement_no text not null check (length(trim(agreement_no)) > 0),
  partner_name text not null check (length(trim(partner_name)) > 0),
  partner_code text not null default '',
  form_data jsonb not null check (jsonb_typeof(form_data) = 'object'),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create index if not exists contract_history_created_at_idx
  on public.contract_history (created_at desc);
create index if not exists contract_history_partner_search_idx
  on public.contract_history (partner_code, partner_name);

insert into public.app_settings (id) values (1) on conflict (id) do nothing;

alter table public.app_settings enable row level security;
alter table public.contract_templates enable row level security;
alter table public.contract_history enable row level security;

revoke all on public.app_settings, public.contract_templates, public.contract_history from anon;
grant select, insert, update, delete on public.app_settings, public.contract_templates, public.contract_history to authenticated;

-- Restrictive guards also close access left behind by any older permissive policies.
drop policy if exists app_settings_authenticated_guard on public.app_settings;
create policy app_settings_authenticated_guard on public.app_settings as restrictive
  for all to public using (auth.uid() is not null) with check (auth.uid() is not null);
drop policy if exists contract_templates_authenticated_guard on public.contract_templates;
create policy contract_templates_authenticated_guard on public.contract_templates as restrictive
  for all to public using (auth.uid() is not null) with check (auth.uid() is not null);
drop policy if exists contract_history_authenticated_guard on public.contract_history;
create policy contract_history_authenticated_guard on public.contract_history as restrictive
  for all to public using (auth.uid() is not null) with check (auth.uid() is not null);

drop policy if exists app_settings_team_access on public.app_settings;
create policy app_settings_team_access on public.app_settings for all to authenticated
  using (true) with check (id = 1);

drop policy if exists contract_templates_team_access on public.contract_templates;
create policy contract_templates_team_access on public.contract_templates for all to authenticated
  using (true) with check (true);

drop policy if exists contract_history_team_read on public.contract_history;
create policy contract_history_team_read on public.contract_history for select to authenticated using (true);
drop policy if exists contract_history_team_insert on public.contract_history;
create policy contract_history_team_insert on public.contract_history for insert to authenticated
  with check (created_by = auth.uid());
drop policy if exists contract_history_team_delete on public.contract_history;
create policy contract_history_team_delete on public.contract_history for delete to authenticated using (true);

-- Keep existing bucket settings except making this app's contract templates private.
insert into storage.buckets (id, name, public)
values ('contract-templates', 'contract-templates', false)
on conflict (id) do update set public = false;

drop policy if exists contract_templates_storage_authenticated_guard on storage.objects;
create policy contract_templates_storage_authenticated_guard on storage.objects as restrictive
  for all to public
  using (bucket_id <> 'contract-templates' or auth.uid() is not null)
  with check (bucket_id <> 'contract-templates' or auth.uid() is not null);

drop policy if exists contract_templates_storage_team_access on storage.objects;
create policy contract_templates_storage_team_access on storage.objects for all to authenticated
  using (bucket_id = 'contract-templates')
  with check (bucket_id = 'contract-templates');

commit;
