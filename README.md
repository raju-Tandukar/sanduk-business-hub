# Sanduk Business Hub

Cloud-ready multi-division business management foundation for Sanduk Online Store and Sanduk Trading.

## Stack
- Next.js 15 / React 19 / TypeScript
- Supabase Auth + PostgreSQL + Row Level Security
- Shared organization, product catalog, inventory and accounting
- NPR primary currency; CNY and USD supported

## Local development (macOS)
1. Install Node.js 20 LTS or newer and Git.
2. Copy `.env.example` to `.env.local`.
3. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` from Supabase Dashboard > Project Settings > API.
4. Install dependencies: `npm install`.
5. Start the app: `npm run dev`.
6. Open http://localhost:3000.

## Database migrations
Apply in this order in the Supabase SQL Editor:
1. `supabase/migrations/0001_foundation.sql` (already applied in the existing project).
2. `supabase/migrations/0002_auth_permissions.sql`.

The second migration adds tenant-safe user-role assignments, organization permission helpers and RLS policies. It also restores nullable business_unit_id for organization-wide roles. Do not skip it. RLS enabled without policies means application queries are denied.

## Create the first administrator
1. In Supabase Dashboard > Authentication > Users, create/invite the intended administrator.
2. Copy that user's UUID.
3. Open `supabase/setup/0003_bootstrap_sanduk.sql` and replace the zero UUID (`00000000-0000-0000-0000-000000000000`) with the UUID and edit `v_admin_name`.
4. Run the script once in Supabase SQL Editor.
5. The script creates Sanduk, Sanduk Online Store, Sanduk Trading, an Owner role, all permissions and the first admin profile.
6. Sign in at `/login` using that Auth user's credentials.

Do not enable unrestricted public sign-up. New team members should be invited by an authorized administrator and provisioned with a profile and role assignment through a trusted administrative workflow.

## Security notes
- Only the Supabase publishable/anon key is used by the app. Never expose a service-role key in browser code or a `NEXT_PUBLIC_*` variable.
- The app validates sessions with `auth.getUser()` and refreshes cookies in `middleware.ts`.
- Organization membership is derived from the authenticated user's active `user_profiles` row, not from a client-supplied organization ID.
- RLS policies protect organization data; role grants are checked in PostgreSQL.
- The initial owner role has the wildcard permission. Do not grant `*` to ordinary staff roles.
- The initial policy set grants organization members read access to shared operational data; writes require the corresponding permission code. Review finer business-unit restrictions before adding staff accounts.

## Verification
After applying migrations and bootstrap:
- Sign in at `/login`.
- `/dashboard` should display Sanduk and both business units.
- Sign out, then confirm `/dashboard` redirects to `/login`.
- In Supabase SQL Editor, verify that the profile and role assignment exist.
- Test data access using a non-owner account before inviting real staff.

### Permission scope in this milestone
The initial `has_permission()` helper accepts organization-wide role assignments only (`business_unit_id IS NULL`). Unit-specific assignments are deliberately fail-closed and do not grant access yet. This avoids accidentally allowing a user assigned to one division to access every division through tables that do not yet carry business-unit ownership. A later authorization increment should add table-specific business-unit checks before unit-scoped roles are issued.
