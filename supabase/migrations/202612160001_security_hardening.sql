-- =============================================================================
-- Security hardening (December 2026 audit)
--
-- 1. Delete the test admin that 202603250005_seed_test_admin.sql created.
-- 2. Customers can no longer change their own role or reward points.
-- 3. Customers and guests can no longer write orders or order items directly
--    through the public API; /api/orders now writes them with the server key.
--    Staff keep direct insert for walk-in orders.
-- 4. Discount codes are no longer readable by every signed-in user.
-- 5. Stock functions can only be called from the server.
-- =============================================================================

-- 1. Seeded test admin --------------------------------------------------------
delete from public.profiles where id = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
delete from auth.users      where id = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';

-- 2. Profiles: only name and phone are self-editable ---------------------------
-- The profiles_self_update policy has no column limit, so a customer could
-- set role = 'admin' or give themselves points. Role and points changes go
-- through admin routes that use the service role key.
revoke update on public.profiles from anon, authenticated;
grant update (name, phone, updated_at) on public.profiles to authenticated;

-- 3. Orders and order items ----------------------------------------------------
-- The old policies let anyone insert an order (and its items with any
-- unit_price) straight through the API, skipping the server's pricing.
drop policy if exists "orders_insert_owner_or_guest" on public.orders;
drop policy if exists "order_items_insert_scope" on public.order_items;

revoke insert on public.orders, public.order_items from anon;

drop policy if exists "orders_insert_staff" on public.orders;
create policy "orders_insert_staff"
on public.orders for insert
to authenticated
with check (public.is_staff(auth.uid()));

drop policy if exists "order_items_insert_staff" on public.order_items;
create policy "order_items_insert_staff"
on public.order_items for insert
to authenticated
with check (public.is_staff(auth.uid()));

-- 4. Discount codes --------------------------------------------------------------
-- Any signed-in user could list every code. Codes are now checked on the
-- server (/api/discounts/validate and /api/orders). Admins still read and
-- write through discount_codes_admin_write.
drop policy if exists "discount_codes_authenticated_read" on public.discount_codes;

-- 5. Stock functions -------------------------------------------------------------
-- Both are SECURITY DEFINER and were callable by anyone, so stock could be
-- raised or lowered at will (reserve_menu_item_stock accepts negative amounts).
alter function public.reserve_menu_item_stock(uuid, integer) set search_path = public;
revoke execute on function public.reserve_menu_item_stock(uuid, integer) from public, anon, authenticated;
grant execute on function public.reserve_menu_item_stock(uuid, integer) to service_role;

alter function public.decrement_inventory_stock(uuid, numeric) set search_path = public;
revoke execute on function public.decrement_inventory_stock(uuid, numeric) from public, anon, authenticated;
grant execute on function public.decrement_inventory_stock(uuid, numeric) to service_role;
