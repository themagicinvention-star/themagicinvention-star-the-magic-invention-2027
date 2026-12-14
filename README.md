# The Magic Invention 2027

Bilingual youth innovation platform (Arabic RTL / English LTR) for institutional and team registration, project submissions, judge/volunteer applications, blind judging, results and certificates.

## Stack
- Next.js 15 / React 19 / TypeScript
- Supabase Auth, PostgreSQL, Row Level Security and private Storage
- Designed to start on free tiers; provider quotas and inactivity limits apply.

## Local setup
1. Create a dedicated Supabase project for this app. Do not reuse another project's database.
2. Run `supabase/schema.sql` in the Supabase SQL Editor.
3. Copy `.env.example` to `.env.local` and set the Supabase project URL and anon key.
4. Run `npm install` then `npm run dev`.

## Security notes
- Never put a Supabase service-role key in client code.
- Keep uploaded files in private buckets and use authenticated signed URLs.
- Admin accounts must be promoted manually by a trusted owner.
- Judge views must expose project content only; never return team names, member names, institution names or applicant identity.
- Review RLS policies and test them with separate participant, judge and admin accounts before accepting real applications.

## Current status
Initial repository scaffold and database schema are committed. Public landing and a preliminary registration UI are present; production-ready authentication, uploads, admin workflows, scoring, bilingual switching, deployment and end-to-end security tests remain to be implemented.
