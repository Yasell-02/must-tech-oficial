-- MUST TECH: esquema inicial Supabase. Ejecutar completo en SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.orders (
 id uuid primary key default gen_random_uuid(),
 order_number text not null unique,
 customer_name text not null,
 customer_phone text not null,
 customer_email text,
 delivery_type text,
 delivery_details text,
 date_wanted date,
 notes text,
 total numeric(10,2) not null check(total >= 0),
 status text not null default 'received' check(status in ('received','reviewing','quoted','in_progress','ready','completed','cancelled')),
 payment_status text not null default 'pending' check(payment_status in ('pending','proof_received','confirmed','rejected')),
 payment_method text not null default 'Yappy manual',
 proof_path text,
 invoice_number text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.order_items (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.orders(id) on delete cascade,
 product_code text not null,
 product_name text not null,
 quantity integer not null check(quantity > 0),
 unit_price numeric(10,2) not null check(unit_price >= 0),
 line_total numeric(10,2) not null check(line_total >= 0)
);
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text,
 role text not null default 'admin' check(role in ('admin','staff')),
 created_at timestamptz not null default now()
);
create or replace function public.is_staff() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and role in ('admin','staff')); $$;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.profiles enable row level security;
-- Los pedidos públicos se crean mediante RPC SECURITY DEFINER; no se exponen lecturas públicas.
drop policy if exists "public create orders" on public.orders;
drop policy if exists "public create order items" on public.order_items;
create or replace function public.submit_order(p_order jsonb)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_order public.orders; v_item jsonb;
begin
  if coalesce(p_order->'customer'->>'name','') = '' or coalesce(p_order->'customer'->>'phone','') = '' then
    raise exception 'Nombre y teléfono son obligatorios';
  end if;
  insert into public.orders(order_number,customer_name,customer_phone,customer_email,delivery_type,delivery_details,date_wanted,notes,total,status,payment_status,payment_method)
  values(p_order->>'order_number',p_order->'customer'->>'name',p_order->'customer'->>'phone',nullif(p_order->'customer'->>'email',''),p_order->'customer'->>'deliveryType',p_order->'customer'->>'delivery',nullif(p_order->'customer'->>'dateWanted','')::date,p_order->'customer'->>'notes',(p_order->>'total')::numeric,'received','pending','Yappy manual') returning * into v_order;
  for v_item in select * from jsonb_array_elements(p_order->'items') loop
    insert into public.order_items(order_id,product_code,product_name,quantity,unit_price,line_total)
    values(v_order.id,v_item->>'id',v_item->>'name',(v_item->>'qty')::integer,(v_item->>'price')::numeric,((v_item->>'qty')::integer*(v_item->>'price')::numeric));
  end loop;
  return jsonb_build_object('id',v_order.id,'order_number',v_order.order_number);
end; $$;
revoke all on function public.submit_order(jsonb) from public;
grant execute on function public.submit_order(jsonb) to anon, authenticated;
drop policy if exists "staff read orders" on public.orders;
create policy "staff read orders" on public.orders for select to authenticated using(public.is_staff());
drop policy if exists "staff update orders" on public.orders;
create policy "staff update orders" on public.orders for update to authenticated using(public.is_staff()) with check(public.is_staff());
drop policy if exists "public create order items" on public.order_items;
create policy "public create order items" on public.order_items for insert to anon, authenticated with check(exists(select 1 from public.orders o where o.id=order_id and o.status='received'));
drop policy if exists "staff read order items" on public.order_items;
create policy "staff read order items" on public.order_items for select to authenticated using(public.is_staff());
drop policy if exists "staff manage order items" on public.order_items;
create policy "staff manage order items" on public.order_items for all to authenticated using(public.is_staff()) with check(public.is_staff());
drop policy if exists "user read own profile" on public.profiles;
create policy "user read own profile" on public.profiles for select to authenticated using(id=auth.uid());
-- El perfil admin se inserta manualmente desde el SQL Editor por el propietario del proyecto.
create or replace function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end; $$;
drop trigger if exists orders_updated_at on public.orders;
create trigger orders_updated_at before update on public.orders for each row execute function public.set_updated_at();
-- Bucket privado para documentos. Solo el personal autenticado puede leer/crear.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('order-documents','order-documents',false,10485760,array['application/pdf','image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
drop policy if exists "staff read order documents" on storage.objects;
create policy "staff read order documents" on storage.objects for select to authenticated using(bucket_id='order-documents' and public.is_staff());
drop policy if exists "staff upload order documents" on storage.objects;
create policy "staff upload order documents" on storage.objects for insert to authenticated with check(bucket_id='order-documents' and public.is_staff());
