-- Sanduk Business Hub: organization membership, permission helpers and RLS policies.
-- Apply only after 0001_foundation.sql. This migration is designed for Supabase PostgreSQL.

begin;

-- Make user-role assignments explicitly tenant-scoped. The old primary key also
-- forced business_unit_id to NOT NULL; the replacement permits organization-wide roles.
alter table public.user_roles drop constraint if exists user_roles_pkey;
-- The original primary key implicitly made business_unit_id NOT NULL.
-- Organization-wide roles use NULL, so explicitly restore nullable semantics.
alter table public.user_roles alter column business_unit_id drop not null;
alter table public.user_roles add column if not exists organization_id uuid;
update public.user_roles ur
set organization_id = r.organization_id
from public.roles r
where r.id = ur.role_id and ur.organization_id is null;
alter table public.user_roles alter column organization_id set not null;
alter table public.user_roles add constraint user_roles_pkey
  primary key (user_id, role_id, organization_id);
create unique index if not exists user_roles_assignment_unique
  on public.user_roles (user_id, role_id, business_unit_id) nulls not distinct;

alter table public.user_roles
  add constraint user_roles_user_org_fk
  foreign key (user_id, organization_id)
  references public.user_profiles(id, organization_id) on delete cascade;
alter table public.user_roles
  add constraint user_roles_role_org_fk
  foreign key (role_id, organization_id)
  references public.roles(id, organization_id) on delete cascade;
alter table public.user_roles
  add constraint user_roles_business_unit_org_fk
  foreign key (business_unit_id, organization_id)
  references public.business_units(id, organization_id);

-- Prevent cross-organization parent references in hierarchical tables.
alter table public.product_categories
  add constraint product_categories_parent_org_fk
  foreign key (parent_id, organization_id)
  references public.product_categories(id, organization_id);
alter table public.chart_of_accounts
  add constraint chart_of_accounts_parent_org_fk
  foreign key (parent_id, organization_id)
  references public.chart_of_accounts(id, organization_id);

-- Global permission vocabulary. A role receives permissions; users receive roles.
insert into public.permissions (code, description) values
 ('*', 'All Sanduk permissions (reserved for the initial owner role)'),
 ('organization.manage', 'Manage organization settings and business units'),
 ('users.manage', 'Invite, deactivate and assign users'),
 ('roles.manage', 'Manage roles and role permissions'),
 ('products.read', 'View products and product variants'),
 ('products.write', 'Create and update products'),
 ('inventory.read', 'View inventory and stock movements'),
 ('inventory.write', 'Record and adjust inventory movements'),
 ('purchases.read', 'View suppliers, purchase orders and shipments'),
 ('purchases.write', 'Create and manage purchasing records'),
 ('sales.read', 'View customers and sales orders'),
 ('sales.write', 'Create and manage sales orders'),
 ('accounting.read', 'View accounting records'),
 ('accounting.write', 'Create and manage accounting records'),
 ('reports.read', 'View business reports'),
 ('audit.read', 'View audit logs')
on conflict (code) do nothing;

-- Helpers are SECURITY DEFINER to avoid recursive RLS evaluation when policies
-- inspect the caller's own profile and role grants. They expose only booleans/IDs.
create or replace function public.current_organization_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select up.organization_id
  from public.user_profiles up
  where up.id = (select auth.uid())
    and up.is_active = true
  limit 1;
$$;

create or replace function public.has_permission(required_permission text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_profiles up
    join public.user_roles ur
      on ur.user_id = up.id and ur.organization_id = up.organization_id
    join public.roles r
      on r.id = ur.role_id and r.organization_id = up.organization_id
    join public.role_permissions rp on rp.role_id = r.id
    join public.permissions p on p.id = rp.permission_id
    where up.id = (select auth.uid())
      and up.is_active = true
      and r.code <> 'disabled'
      and (p.code = required_permission or p.code = '*')
      -- This milestone intentionally activates organization-wide grants only.
      -- Unit-scoped grants remain non-authorizing until table-specific scope checks
      -- are added; this is fail-closed rather than accidentally granting all units.
      and ur.business_unit_id is null
  );
$$;

revoke all on function public.current_organization_id() from public, anon;
revoke all on function public.has_permission(text) from public, anon;
grant execute on function public.current_organization_id() to authenticated;
grant execute on function public.has_permission(text) to authenticated;

-- Organizations and shared setup data.
drop policy if exists organizations_read_member on public.organizations;
create policy organizations_read_member on public.organizations
  for select to authenticated
  using (id = (select public.current_organization_id()));

drop policy if exists business_units_read_member on public.business_units;
create policy business_units_read_member on public.business_units
  for select to authenticated
  using (organization_id = (select public.current_organization_id()));
drop policy if exists business_units_manage on public.business_units;
create policy business_units_manage on public.business_units
  for all to authenticated
  using (organization_id = (select public.current_organization_id())
         and (select public.has_permission('organization.manage')))
  with check (organization_id = (select public.current_organization_id())
         and (select public.has_permission('organization.manage')));

-- Profile visibility: members can see colleagues; only self or a user manager
-- may update a profile. Organization and active-state changes are restricted below.
drop policy if exists user_profiles_read_member on public.user_profiles;
create policy user_profiles_read_member on public.user_profiles
  for select to authenticated
  using (organization_id = (select public.current_organization_id()));
drop policy if exists user_profiles_insert_managed on public.user_profiles;
create policy user_profiles_insert_managed on public.user_profiles
  for insert to authenticated
  with check (organization_id = (select public.current_organization_id())
         and (select public.has_permission('users.manage')));
drop policy if exists user_profiles_update_managed on public.user_profiles;
create policy user_profiles_update_managed on public.user_profiles
  for update to authenticated
  using (organization_id = (select public.current_organization_id())
         and (id = (select auth.uid()) or (select public.has_permission('users.manage'))))
  with check (organization_id = (select public.current_organization_id())
         and (id = (select auth.uid()) or (select public.has_permission('users.manage'))));

-- Permission catalog is global and read-only to application users.
drop policy if exists permissions_read_authenticated on public.permissions;
create policy permissions_read_authenticated on public.permissions
  for select to authenticated using (true);

-- Role and assignment administration.
drop policy if exists roles_read_member on public.roles;
create policy roles_read_member on public.roles for select to authenticated
  using (organization_id = (select public.current_organization_id()));
drop policy if exists roles_manage on public.roles;
create policy roles_manage on public.roles for all to authenticated
  using (organization_id = (select public.current_organization_id())
         and (select public.has_permission('roles.manage')))
  with check (organization_id = (select public.current_organization_id())
         and (select public.has_permission('roles.manage')));

drop policy if exists role_permissions_read_member on public.role_permissions;
create policy role_permissions_read_member on public.role_permissions for select to authenticated
  using (exists (select 1 from public.roles r
    where r.id = role_permissions.role_id
      and r.organization_id = (select public.current_organization_id())));
drop policy if exists role_permissions_manage on public.role_permissions;
create policy role_permissions_manage on public.role_permissions for all to authenticated
  using ((select public.has_permission('roles.manage')) and exists (
    select 1 from public.roles r where r.id = role_permissions.role_id
      and r.organization_id = (select public.current_organization_id())))
  with check ((select public.has_permission('roles.manage')) and exists (
    select 1 from public.roles r where r.id = role_permissions.role_id
      and r.organization_id = (select public.current_organization_id())));

drop policy if exists user_roles_read_member on public.user_roles;
create policy user_roles_read_member on public.user_roles for select to authenticated
  using (organization_id = (select public.current_organization_id()));
drop policy if exists user_roles_manage on public.user_roles;
create policy user_roles_manage on public.user_roles for all to authenticated
  using (organization_id = (select public.current_organization_id())
         and (select public.has_permission('users.manage')))
  with check (organization_id = (select public.current_organization_id())
         and (select public.has_permission('users.manage')));

-- Tenant data: all active members can read shared records; writes require the
-- matching capability. This keeps inventory/catalog shared across divisions,
-- while business_unit_id continues to record operational ownership.
do $$
declare
  item record;
begin
  for item in
    select * from (values
      ('product_categories','products.read','products.write'),
      ('products','products.read','products.write'),
      ('product_variants','products.read','products.write'),
      ('price_lists','products.read','products.write'),
      ('price_list_items','products.read','products.write'),
      ('warehouses','inventory.read','inventory.write'),
      ('inventory_movements','inventory.read','inventory.write'),
      ('stock_reservations','inventory.read','inventory.write'),
      ('suppliers','purchases.read','purchases.write'),
      ('purchase_orders','purchases.read','purchases.write'),
      ('purchase_order_items','purchases.read','purchases.write'),
      ('shipments','purchases.read','purchases.write'),
      ('import_expenses','purchases.read','purchases.write'),
      ('goods_receipts','inventory.read','inventory.write'),
      ('customers','sales.read','sales.write'),
      ('sales_channels','sales.read','sales.write'),
      ('sales_orders','sales.read','sales.write'),
      ('sales_order_items','sales.read','sales.write'),
      ('chart_of_accounts','accounting.read','accounting.write'),
      ('accounting_periods','accounting.read','accounting.write'),
      ('journal_entries','accounting.read','accounting.write'),
      ('journal_lines','accounting.read','accounting.write'),
      ('audit_logs','audit.read','audit.read')
    ) as t(table_name, read_permission, write_permission)
  loop
    execute format('drop policy if exists tenant_read_member on public.%I', item.table_name);
    execute format('create policy tenant_read_member on public.%I for select to authenticated using (organization_id = (select public.current_organization_id()) and (select public.has_permission(%L)))', item.table_name, item.read_permission);
    execute format('drop policy if exists tenant_write_permission on public.%I', item.table_name);
    if item.table_name = 'audit_logs' then
      execute format('create policy tenant_write_permission on public.%I for insert to authenticated with check (organization_id = (select public.current_organization_id()) and (select public.has_permission(''audit.read'')))', item.table_name);
    else
      execute format('create policy tenant_write_permission on public.%I for all to authenticated using (organization_id = (select public.current_organization_id()) and (select public.has_permission(%L))) with check (organization_id = (select public.current_organization_id()) and (select public.has_permission(%L)))', item.table_name, item.write_permission, item.write_permission);
    end if;
  end loop;
end $$;

-- No public or anonymous signup path can create organizations, profiles or roles.
-- The first owner is provisioned only by the SQL bootstrap script / trusted admin.
revoke insert, update, delete on public.organizations from anon, authenticated;
revoke insert, delete on public.user_profiles from anon, authenticated;
grant insert on public.user_profiles to authenticated;
-- user_roles writes remain available only through the users.manage RLS policy.

commit;
