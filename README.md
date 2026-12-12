# Sanduk Business Hub

A cloud-based business management foundation for:
- Sanduk Online Store (retail and wholesale)
- Sanduk Trading (international sourcing and imports)

The initial release uses a Next.js App Router application and Supabase/PostgreSQL.

## Requirements

- Node.js 20.9 or newer
- npm
- Git
- A Supabase account and a new Supabase project
- A GitHub account

## 1. Run locally

```bash
npm install
cp .env.example .env.local
npm run dev
```

Open http://localhost:3000.

The dashboard currently uses clearly labelled placeholder metrics. It does not yet read live business data.

## 2. Create Supabase project

1. Create a new project in the Supabase dashboard.
2. Save the project URL and publishable/anon key.
3. Copy `.env.example` to `.env.local`.
4. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`.
5. Open Supabase SQL Editor.
6. Apply `supabase/migrations/0001_foundation.sql`.

**Security:** This foundation enables RLS but deliberately creates no permissive policies. Do not add production data or expose tables to users until organization membership, authorization functions and RLS policies are implemented and tested. Never put a service-role key in a browser environment variable.

## 3. Health check

With the app running, visit:

`http://localhost:3000/api/health`

Expected response includes `"status": "ok"`.

## 4. Create GitHub repository

Create an empty private repository named `sanduk-business-hub`, then:

```bash
git init
git add .
git commit -m "Initial Sanduk Business Hub foundation"
git branch -M main
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/sanduk-business-hub.git
git push -u origin main
```

Replace `YOUR_GITHUB_USERNAME` with your GitHub username.

## 5. Currency policy

- Base/reporting currency: NPR
- Supported transaction currencies: NPR, CNY and USD
- Persist the exchange rate used on each foreign-currency transaction.
- Store accounting ledger values in NPR while retaining original transaction currency and amount.
- Never silently replace historical exchange rates with current rates.

## 6. Current scope

Included:
- Responsive admin dashboard shell
- Online Store and Trading division overview
- Navigation placeholders for core modules
- Supabase client helper
- Health-check API
- Initial multi-division PostgreSQL schema
- NPR/CNY/USD organization currency defaults

Not yet implemented:
- Login UI and complete server-side session handling
- Organization onboarding and first-admin bootstrap
- RLS authorization policies
- Product, supplier and order CRUD
- Inventory posting/reservation functions
- Accounting posting engine
- Storefront checkout
- External channel integrations

These are planned follow-on tasks. The SQL migration is a starting schema, not production-ready accounting or inventory software.

## 7. Suggested next milestones

1. Secure organization bootstrap and RLS policies.
2. Authentication and user/role administration.
3. Product and category management.
4. Stock ledger and safe reservation functions.
5. Supplier and purchase order workflows.
6. Sales, invoicing and accounting posting.
7. Public storefront and integrations.
