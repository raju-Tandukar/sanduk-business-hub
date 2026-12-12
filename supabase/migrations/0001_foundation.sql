-- Sanduk Business Hub: foundational multi-division schema.
-- Apply in a new Supabase project using the SQL Editor or Supabase CLI.
-- Never expose the service_role key in browser code.

create extension if not exists pgcrypto;

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  base_currency char(3) not null default 'NPR',
  supported_currencies char(3)[] not null default array['NPR','CNY','USD']::char(3)[],
  timezone text not null default 'Asia/Kathmandu',
  created_at timestamptz not null default now()
);

create table public.business_units (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  code text not null,
  name text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id, code),
  unique (id, organization_id)
);

create table public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  organization_id uuid not null references public.organizations(id),
  full_name text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, organization_id)
);

create table public.roles (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  code text not null,
  name text not null,
  unique (organization_id, code),
  unique (id, organization_id)
);

create table public.permissions (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  description text
);

create table public.role_permissions (
  role_id uuid not null references public.roles(id) on delete cascade,
  permission_id uuid not null references public.permissions(id) on delete cascade,
  primary key (role_id, permission_id)
);

create table public.user_roles (
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  role_id uuid not null references public.roles(id) on delete cascade,
  business_unit_id uuid references public.business_units(id),
  primary key (user_id, role_id, business_unit_id)
);

create table public.product_categories (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  parent_id uuid references public.product_categories(id),
  name text not null,
  created_at timestamptz not null default now(),
  unique (id, organization_id)
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  category_id uuid,
  name text not null,
  description text,
  brand text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, organization_id),
  foreign key (category_id, organization_id)
    references public.product_categories(id, organization_id)
);

create table public.product_variants (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  product_id uuid not null,
  sku text not null,
  barcode text,
  variant_name text,
  unit text not null default 'pcs',
  reorder_level numeric(18,3) not null default 0 check (reorder_level >= 0),
  is_active boolean not null default true,
  unique (organization_id, sku),
  unique (id, organization_id),
  foreign key (product_id, organization_id)
    references public.products(id, organization_id)
);

create table public.price_lists (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  code text not null,
  name text not null,
  price_type text not null check (price_type in ('retail','wholesale')),
  currency char(3) not null default 'NPR',
  is_active boolean not null default true,
  unique (organization_id, code),
  unique (id, organization_id)
);

create table public.price_list_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  price_list_id uuid not null,
  variant_id uuid not null,
  unit_price numeric(18,2) not null check (unit_price >= 0),
  minimum_quantity numeric(18,3) not null default 1 check (minimum_quantity > 0),
  unique (price_list_id, variant_id, minimum_quantity),
  foreign key (price_list_id, organization_id)
    references public.price_lists(id, organization_id),
  foreign key (variant_id, organization_id)
    references public.product_variants(id, organization_id)
);

create table public.warehouses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  code text not null,
  name text not null,
  address text,
  is_active boolean not null default true,
  unique (organization_id, code),
  unique (id, organization_id)
);

create table public.inventory_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  business_unit_id uuid not null,
  warehouse_id uuid not null,
  variant_id uuid not null,
  movement_type text not null check (
    movement_type in ('receipt','sale','return','adjustment','transfer_in','transfer_out','opening')
  ),
  quantity_delta numeric(18,3) not null check (quantity_delta <> 0),
  unit_cost_npr numeric(18,4) not null default 0 check (unit_cost_npr >= 0),
  reference_type text,
  reference_id uuid,
  occurred_at timestamptz not null default now(),
  created_by uuid references public.user_profiles(id),
  foreign key (business_unit_id, organization_id)
    references public.business_units(id, organization_id),
  foreign key (warehouse_id, organization_id)
    references public.warehouses(id, organization_id),
  foreign key (variant_id, organization_id)
    references public.product_variants(id, organization_id)
);

create index inventory_movements_balance_idx
  on public.inventory_movements (organization_id, warehouse_id, variant_id, occurred_at);

create table public.stock_reservations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  warehouse_id uuid not null,
  variant_id uuid not null,
  reference_type text not null,
  reference_id uuid not null,
  quantity numeric(18,3) not null check (quantity > 0),
  status text not null default 'reserved' check (status in ('reserved','released','fulfilled','expired')),
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  foreign key (warehouse_id, organization_id)
    references public.warehouses(id, organization_id),
  foreign key (variant_id, organization_id)
    references public.product_variants(id, organization_id)
);

create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  name text not null,
  country text,
  contact_name text,
  email text,
  phone text,
  default_currency char(3) not null default 'CNY',
  address text,
  created_at timestamptz not null default now(),
  unique (id, organization_id)
);

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  name text not null,
  phone text,
  email text,
  customer_type text not null default 'retail' check (customer_type in ('retail','wholesale')),
  billing_address text,
  shipping_address text,
  credit_limit_npr numeric(18,2) not null default 0,
  created_at timestamptz not null default now(),
  unique (id, organization_id)
);

create table public.sales_channels (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  code text not null,
  name text not null,
  unique (organization_id, code),
  unique (id, organization_id)
);

create table public.purchase_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  business_unit_id uuid not null,
  supplier_id uuid not null,
  order_number text not null,
  order_date date not null,
  currency char(3) not null,
  exchange_rate_to_npr numeric(18,8) not null check (exchange_rate_to_npr > 0),
  status text not null default 'draft',
  total_amount_foreign numeric(18,2) not null default 0,
  created_at timestamptz not null default now(),
  unique (organization_id, order_number),
  unique (id, organization_id),
  foreign key (business_unit_id, organization_id)
    references public.business_units(id, organization_id),
  foreign key (supplier_id, organization_id)
    references public.suppliers(id, organization_id)
);

create table public.purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  purchase_order_id uuid not null,
  variant_id uuid not null,
  quantity numeric(18,3) not null check (quantity > 0),
  unit_price_foreign numeric(18,4) not null check (unit_price_foreign >= 0),
  line_total_foreign numeric(18,2) not null check (line_total_foreign >= 0),
  foreign key (purchase_order_id, organization_id)
    references public.purchase_orders(id, organization_id),
  foreign key (variant_id, organization_id)
    references public.product_variants(id, organization_id)
);

create table public.shipments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  purchase_order_id uuid not null,
  shipment_reference text,
  shipping_method text,
  origin_country text,
  destination_country text not null default 'Nepal',
  departure_date date,
  arrival_date date,
  status text not null default 'pending',
  unique (id, organization_id),
  foreign key (purchase_order_id, organization_id)
    references public.purchase_orders(id, organization_id)
);

create table public.import_expenses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  shipment_id uuid not null,
  expense_type text not null,
  description text,
  currency char(3) not null default 'NPR',
  amount_foreign numeric(18,2) not null check (amount_foreign >= 0),
  exchange_rate_to_npr numeric(18,8) not null check (exchange_rate_to_npr > 0),
  amount_npr numeric(18,2) not null check (amount_npr >= 0),
  allocation_method text not null default 'value'
    check (allocation_method in ('value','quantity','weight','manual')),
  foreign key (shipment_id, organization_id)
    references public.shipments(id, organization_id)
);

create table public.goods_receipts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  purchase_order_id uuid not null,
  warehouse_id uuid not null,
  receipt_number text not null,
  received_at timestamptz not null default now(),
  status text not null default 'draft',
  unique (organization_id, receipt_number),
  foreign key (purchase_order_id, organization_id)
    references public.purchase_orders(id, organization_id),
  foreign key (warehouse_id, organization_id)
    references public.warehouses(id, organization_id)
);

create table public.sales_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  business_unit_id uuid not null,
  customer_id uuid,
  channel_id uuid,
  order_number text not null,
  order_date timestamptz not null default now(),
  order_type text not null check (order_type in ('retail','wholesale')),
  status text not null default 'draft',
  currency char(3) not null default 'NPR',
  subtotal_npr numeric(18,2) not null default 0,
  tax_npr numeric(18,2) not null default 0,
  discount_npr numeric(18,2) not null default 0,
  total_npr numeric(18,2) not null default 0,
  unique (organization_id, order_number),
  unique (id, organization_id),
  foreign key (business_unit_id, organization_id)
    references public.business_units(id, organization_id),
  foreign key (customer_id, organization_id)
    references public.customers(id, organization_id),
  foreign key (channel_id, organization_id)
    references public.sales_channels(id, organization_id)
);

create table public.sales_order_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  order_id uuid not null,
  variant_id uuid not null,
  quantity numeric(18,3) not null check (quantity > 0),
  unit_price_npr numeric(18,2) not null check (unit_price_npr >= 0),
  discount_npr numeric(18,2) not null default 0,
  tax_npr numeric(18,2) not null default 0,
  line_total_npr numeric(18,2) not null,
  foreign key (order_id, organization_id)
    references public.sales_orders(id, organization_id),
  foreign key (variant_id, organization_id)
    references public.product_variants(id, organization_id)
);

create table public.chart_of_accounts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  account_code text not null,
  account_name text not null,
  account_type text not null check (
    account_type in ('asset','liability','equity','revenue','expense')
  ),
  parent_id uuid references public.chart_of_accounts(id),
  is_active boolean not null default true,
  unique (organization_id, account_code),
  unique (id, organization_id)
);

create table public.accounting_periods (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  period_name text not null,
  start_date date not null,
  end_date date not null,
  status text not null default 'open' check (status in ('open','closed')),
  check (end_date >= start_date),
  unique (id, organization_id)
);

create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  business_unit_id uuid,
  period_id uuid not null,
  entry_number text not null,
  entry_date date not null,
  description text,
  reference_type text,
  reference_id uuid,
  status text not null default 'draft' check (status in ('draft','posted','reversed')),
  posted_at timestamptz,
  created_by uuid references public.user_profiles(id),
  unique (organization_id, entry_number),
  unique (id, organization_id),
  foreign key (business_unit_id, organization_id)
    references public.business_units(id, organization_id),
  foreign key (period_id, organization_id)
    references public.accounting_periods(id, organization_id)
);

create table public.journal_lines (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  journal_entry_id uuid not null,
  account_id uuid not null,
  debit_npr numeric(18,2) not null default 0 check (debit_npr >= 0),
  credit_npr numeric(18,2) not null default 0 check (credit_npr >= 0),
  transaction_currency char(3) not null default 'NPR',
  foreign_amount numeric(18,2),
  exchange_rate_to_npr numeric(18,8) not null default 1,
  description text,
  check (not (debit_npr > 0 and credit_npr > 0)),
  foreign key (journal_entry_id, organization_id)
    references public.journal_entries(id, organization_id),
  foreign key (account_id, organization_id)
    references public.chart_of_accounts(id, organization_id)
);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  user_id uuid references public.user_profiles(id),
  action text not null,
  entity_type text not null,
  entity_id uuid,
  old_values jsonb,
  new_values jsonb,
  created_at timestamptz not null default now()
);

-- Enable RLS. Access policies are intentionally added in a later migration
-- after the organization-membership bootstrap and authorization functions exist.
alter table public.organizations enable row level security;
alter table public.business_units enable row level security;
alter table public.user_profiles enable row level security;
alter table public.roles enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.user_roles enable row level security;
alter table public.product_categories enable row level security;
alter table public.products enable row level security;
alter table public.product_variants enable row level security;
alter table public.price_lists enable row level security;
alter table public.price_list_items enable row level security;
alter table public.warehouses enable row level security;
alter table public.inventory_movements enable row level security;
alter table public.stock_reservations enable row level security;
alter table public.suppliers enable row level security;
alter table public.customers enable row level security;
alter table public.sales_channels enable row level security;
alter table public.purchase_orders enable row level security;
alter table public.purchase_order_items enable row level security;
alter table public.shipments enable row level security;
alter table public.import_expenses enable row level security;
alter table public.goods_receipts enable row level security;
alter table public.sales_orders enable row level security;
alter table public.sales_order_items enable row level security;
alter table public.chart_of_accounts enable row level security;
alter table public.accounting_periods enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_lines enable row level security;
alter table public.audit_logs enable row level security;

-- No permissive policies are created here. Application access remains denied
-- until the next migration adds verified organization membership policies.
