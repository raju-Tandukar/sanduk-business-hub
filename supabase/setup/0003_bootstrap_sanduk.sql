-- Run ONCE in Supabase SQL Editor after 0002_auth_permissions.sql.
-- First create the intended administrator in Supabase Dashboard > Authentication > Users.
-- Replace the zero UUID below and edit v_admin_name. Do not create an admin by public sign-up.

do $$
declare
  v_admin_user_id uuid := '00000000-0000-0000-0000-000000000000';
  v_admin_name text := 'Sanduk Administrator';
  v_org_id uuid;
  v_owner_role_id uuid;
  v_online_unit_id uuid;
  v_trading_unit_id uuid;
begin
  if v_admin_user_id = '00000000-0000-0000-0000-000000000000'::uuid then
    raise exception 'Replace the zero UUID with the Auth user UUID first.';
  end if;

  if not exists (select 1 from auth.users where id = v_admin_user_id) then
    raise exception 'The supplied UUID does not exist in auth.users.';
  end if;

  if exists (select 1 from public.user_profiles where id = v_admin_user_id) then
    raise exception 'This Auth user already has a Sanduk profile; bootstrap will not duplicate it.';
  end if;

  insert into public.organizations (name, base_currency, supported_currencies, timezone)
  values ('Sanduk', 'NPR', array['NPR','CNY','USD']::char(3)[], 'Asia/Kathmandu')
  returning id into v_org_id;

  insert into public.business_units (organization_id, code, name)
  values (v_org_id, 'ONLINE_STORE', 'Sanduk Online Store')
  returning id into v_online_unit_id;

  insert into public.business_units (organization_id, code, name)
  values (v_org_id, 'TRADING', 'Sanduk Trading')
  returning id into v_trading_unit_id;

  insert into public.roles (organization_id, code, name)
  values (v_org_id, 'owner', 'Owner / Administrator')
  returning id into v_owner_role_id;

  insert into public.role_permissions (role_id, permission_id)
  select v_owner_role_id, p.id from public.permissions p;

  insert into public.user_profiles (id, organization_id, full_name, is_active)
  values (v_admin_user_id, v_org_id, v_admin_name, true);

  insert into public.user_roles (user_id, role_id, organization_id, business_unit_id)
  values (v_admin_user_id, v_owner_role_id, v_org_id, null);

  raise notice 'Sanduk organization created. Organization ID: %', v_org_id;
  raise notice 'Online Store business unit ID: %', v_online_unit_id;
  raise notice 'Trading business unit ID: %', v_trading_unit_id;
  raise notice 'Initial owner Auth user ID: %', v_admin_user_id;
end $$;
