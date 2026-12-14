-- The Magic Invention 2027: initial schema
-- Run only in a NEW Supabase project created for this application.
create extension if not exists pgcrypto;
create type public.account_kind as enum ('institution','team','judge','volunteer');
create type public.review_state as enum ('pending','approved','rejected','needs_changes');
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade, role text not null default 'participant' check(role in ('admin','participant','judge','volunteer')), display_name text, country text, city text, email text, created_at timestamptz not null default now());
create table public.accounts(id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade, kind public.account_kind not null, display_name text not null, parent_institution_id uuid references public.accounts(id), requested_team_count int check(requested_team_count is null or requested_team_count>0), status public.review_state not null default 'pending', created_at timestamptz not null default now());
create table public.teams(id uuid primary key default gen_random_uuid(), account_id uuid not null references public.accounts(id) on delete cascade, team_name text not null, created_at timestamptz not null default now());
create table public.team_members(id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, member_name text not null, member_order int not null default 1);
create table public.projects(id uuid primary key default gen_random_uuid(), team_id uuid not null unique references public.teams(id) on delete cascade, theme text not null, summary text not null check(array_length(regexp_split_to_array(trim(summary),'\\s+'),1)<=200), problem text not null check(array_length(regexp_split_to_array(trim(problem),'\\s+'),1)<=100), solution text not null check(array_length(regexp_split_to_array(trim(solution),'\\s+'),1)<=100), project_file_path text, video_path text, image_path text, status text not null default 'submitted', submitted_at timestamptz not null default now());
create table public.judge_applications(id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, full_name text not null, country text not null, city text, email text not null, whatsapp text, cv_path text, motivation text, invitation_letter boolean not null default false, application_type public.account_kind not null check(application_type in ('judge','volunteer')), status public.review_state not null default 'pending', created_at timestamptz not null default now());
create table public.assignments(id uuid primary key default gen_random_uuid(), project_id uuid not null references public.projects(id) on delete cascade, judge_id uuid not null references auth.users(id) on delete cascade, assigned_by uuid not null references auth.users(id), created_at timestamptz not null default now(), unique(project_id,judge_id));
create table public.evaluations(id uuid primary key default gen_random_uuid(), assignment_id uuid not null unique references public.assignments(id) on delete cascade, score numeric(5,2), comments text, submitted_at timestamptz, published boolean not null default false);
create table public.certificates(id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, file_path text not null, title text, published boolean not null default false, uploaded_at timestamptz not null default now());
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
alter table public.profiles enable row level security;
alter table public.accounts enable row level security;
alter table public.teams enable row level security;
alter table public.team_members enable row level security;
alter table public.projects enable row level security;
alter table public.judge_applications enable row level security;
alter table public.assignments enable row level security;
alter table public.evaluations enable row level security;
alter table public.certificates enable row level security;
create policy "profile owner or admin read" on public.profiles for select using(id=auth.uid() or public.is_admin());
create policy "profile owner update" on public.profiles for update using(id=auth.uid());
create policy "profile self insert" on public.profiles for insert with check(id=auth.uid());
create policy "account owner/admin read" on public.accounts for select using(owner_id=auth.uid() or public.is_admin());
create policy "account owner create pending" on public.accounts for insert with check(owner_id=auth.uid() and status='pending');
create policy "admin account review" on public.accounts for update using(public.is_admin()) with check(public.is_admin());
create policy "team owner/admin read" on public.teams for select using(public.is_admin() or exists(select 1 from public.accounts a where a.id=account_id and a.owner_id=auth.uid()));
create policy "approved owner create team" on public.teams for insert with check(exists(select 1 from public.accounts a where a.id=account_id and a.owner_id=auth.uid() and a.status='approved'));
create policy "members owner/admin read" on public.team_members for select using(public.is_admin() or exists(select 1 from public.teams t join public.accounts a on a.id=t.account_id where t.id=team_id and a.owner_id=auth.uid()));
create policy "members owner write" on public.team_members for all using(exists(select 1 from public.teams t join public.accounts a on a.id=t.account_id where t.id=team_id and a.owner_id=auth.uid() and a.status='approved')) with check(exists(select 1 from public.teams t join public.accounts a on a.id=t.account_id where t.id=team_id and a.owner_id=auth.uid() and a.status='approved'));
-- Judges can read only assigned project details; team/member identity is intentionally excluded from judge-facing views.
create view public.judge_project_details as select p.id as project_id,p.theme,p.summary,p.problem,p.solution,p.project_file_path,p.video_path,p.image_path from public.projects p join public.assignments a on a.project_id=p.id where a.judge_id=auth.uid();
create policy "project owner/admin read" on public.projects for select using(public.is_admin() or exists(select 1 from public.teams t join public.accounts a on a.id=t.account_id where t.id=team_id and a.owner_id=auth.uid()));
create policy "project owner submit" on public.projects for insert with check(exists(select 1 from public.teams t join public.accounts a on a.id=t.account_id where t.id=team_id and a.owner_id=auth.uid() and a.status='approved'));
create policy "admin project update" on public.projects for update using(public.is_admin()) with check(public.is_admin());
create policy "judge app owner/admin read" on public.judge_applications for select using(user_id=auth.uid() or public.is_admin());
create policy "judge app owner create" on public.judge_applications for insert with check(user_id=auth.uid() and status='pending');
create policy "admin judge app review" on public.judge_applications for update using(public.is_admin()) with check(public.is_admin());
create policy "assignment judge/admin read" on public.assignments for select using(judge_id=auth.uid() or public.is_admin());
create policy "admin assign projects" on public.assignments for insert with check(public.is_admin());
create policy "admin remove assignment" on public.assignments for delete using(public.is_admin());
create policy "evaluation judge/admin read" on public.evaluations for select using(public.is_admin() or exists(select 1 from public.assignments a where a.id=assignment_id and a.judge_id=auth.uid()));
create policy "judge submit evaluation" on public.evaluations for insert with check(exists(select 1 from public.assignments a where a.id=assignment_id and a.judge_id=auth.uid()));
create policy "judge update own evaluation" on public.evaluations for update using(exists(select 1 from public.assignments a where a.id=assignment_id and a.judge_id=auth.uid())) with check(exists(select 1 from public.assignments a where a.id=assignment_id and a.judge_id=auth.uid()));
create policy "admin publish evaluation" on public.evaluations for update using(public.is_admin()) with check(public.is_admin());
create policy "certificate team/admin read" on public.certificates for select using(public.is_admin() or (published and exists(select 1 from public.teams t join public.accounts a on a.id=t.account_id where t.id=team_id and a.owner_id=auth.uid())));
create policy "admin manage certificates" on public.certificates for all using(public.is_admin()) with check(public.is_admin());
-- Storage buckets: create private buckets in Supabase Storage UI: submissions, judge-cvs, certificates.
-- Never expose service_role keys in the browser. Create first admin profile manually after signup.
