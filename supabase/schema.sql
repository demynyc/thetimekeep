-- The Time Keep portal: draft database schema (PostgreSQL / Supabase)
-- Status: DRAFT for owner review. Not yet applied to any database.

create extension if not exists "pgcrypto";

-- ---------- Enums ----------
create type user_role        as enum ('owner','staff','client','seller');
create type product_kind     as enum ('watch','part','band');
create type ticket_stage     as enum ('intake','inspected','diagnosed','in_service','waiting_for_parts',
                                      'completed','shipped','declined','on_hold');  -- all service is by mail
create type event_kind       as enum ('stage_change','note','message','photo');
create type watch_status     as enum ('client_owned','in_stock','prepping','listed','on_hold','sold','traded_in');
create type movement_type    as enum ('automatic','quartz','mechanical');
create type movement_reason  as enum ('received','used_in_repair','sold','put_on_watch','consigned','returned','adjusted','damaged');
create type sale_status      as enum ('counted','disputed');  -- sales count right away
create type po_status        as enum ('draft','ordered','partially_received','received','cancelled');

-- ---------- People ----------
create table profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  full_name     text not null,
  email         text not null unique,
  phone         text,
  roles         user_role[] not null default '{client}',  -- one person can hold two roles
  address       text,
  notes         text,
  active        boolean not null default true,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table clients (
  id                  uuid primary key default gen_random_uuid(),
  client_code         text not null unique,   -- shown to people, e.g. CL-1001
  profile_id          uuid references profiles(id),
  full_name           text not null,
  email               text,
  phone               text,
  preferred_contact   text check (preferred_contact in ('email','text','call')),
  shipping_address    text,               -- default return address
  shopify_customer_id text,
  notes               text,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create table sellers (
  id                     uuid primary key default gen_random_uuid(),
  profile_id             uuid references profiles(id),
  display_name           text not null,
  phone                  text,
  payment_method         text,          -- cash, Zelle, Venmo...
  start_date             date default current_date,
  status                 text not null default 'active' check (status in ('active','paused','ended')),
  notes                  text,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now()
);

-- ---------- Inventory ----------
create table suppliers (
  id        uuid primary key default gen_random_uuid(),
  name      text not null,
  contact   text, email text, phone text, website text, notes text,
  created_at timestamptz not null default now()
);

create table locations (
  id    uuid primary key default gen_random_uuid(),
  name  text not null unique,            -- shop drawer, safe, bench, home...
  seller_id uuid references sellers(id)  -- set when the "location" is a seller holding consigned stock
);

create table products (
  id                  uuid primary key default gen_random_uuid(),
  kind                product_kind not null,
  brand               text,
  model               text,
  name                text not null,
  description         text,
  part_type           text,       -- battery, crystal, crown, stem, gasket, spring bar, clasp, movement...
  compatible_with     text[],     -- movements / models, e.g. {'SR920SW','371'}
  default_cost        numeric(10,2),
  default_price       numeric(10,2),
  shopify_product_id  text,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create table product_variants (
  id             uuid primary key default gen_random_uuid(),
  product_id     uuid not null references products(id) on delete cascade,
  sku            text not null unique,
  barcode        text unique,
  color          text,
  size           text,            -- lug width for bands (18mm, 20mm, 22mm), part size, etc.
  length         text,            -- band length (short / regular / long)
  material       text,            -- Italian leather, rubber, steel, NATO...
  buckle_color   text,
  stitch_color   text,
  supplier_id    uuid references suppliers(id),
  supplier_part_number text,
  unit_cost      numeric(10,2),
  retail_price   numeric(10,2),
  reorder_level  integer not null default 0,
  active         boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

-- Watches for sale are unique items, tracked one by one
-- Every watch gets its own record and a readable ID (TK0001, TK0002...),
-- For now only client watches in for service are tracked (owner_type = 'client');
-- shop-owned watches for sale can be added later with owner_type = 'shop'.
create sequence watch_code_seq start 1;
create table watches (
  id              uuid primary key default gen_random_uuid(),
  watch_code      text not null unique default 'TK' || lpad(nextval('watch_code_seq')::text, 4, '0'),
  owner_type      text not null check (owner_type in ('client','shop')),
  client_id       uuid references clients(id),       -- set for client watches
  product_id      uuid references products(id),
  brand           text not null,
  model           text,
  movement_type   movement_type,                     -- automatic, quartz, mechanical
  caliber         text,                              -- e.g. 7S26, Omega 1120
  reference       text,
  serial_number   text,
  lug_width_mm    numeric(4,1),
  case_size_mm    numeric(4,1),
  case_material   text,
  dial_color      text,
  year            integer,
  condition_grade text,
  box_and_papers  text,
  purchase_price  numeric(10,2),                     -- shop watches: what was paid or credited
  purchased_from  text,
  traded_in_by    uuid references clients(id),       -- when taken as a trade-in
  purchase_date   date,
  asking_price    numeric(10,2),
  status          watch_status not null default 'in_stock',
  location_id     uuid references locations(id),
  shopify_product_id text,
  notes           text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- Which parts fit which watches (by caliber or by lug width)
create table part_compatibility (
  variant_id  uuid not null references product_variants(id) on delete cascade,
  caliber     text,
  lug_width_mm numeric(4,1),
  fits_all    boolean not null default false,
  check (caliber is not null or lug_width_mm is not null or fits_all)
);

create table stock_levels (
  variant_id  uuid not null references product_variants(id) on delete cascade,
  location_id uuid not null references locations(id),
  quantity    integer not null default 0,
  primary key (variant_id, location_id)
);

create table purchase_orders (
  id            uuid primary key default gen_random_uuid(),
  supplier_id   uuid not null references suppliers(id),
  order_date    date not null default current_date,
  status        po_status not null default 'draft',
  order_number  text,             -- supplier's order number
  expected_date date,
  received_date date,
  shipping_cost numeric(10,2) not null default 0,
  tracking      text,
  notes         text,
  created_at    timestamptz not null default now()
);

create table po_items (
  id          uuid primary key default gen_random_uuid(),
  po_id       uuid not null references purchase_orders(id) on delete cascade,
  variant_id  uuid not null references product_variants(id),
  quantity    integer not null check (quantity > 0),
  unit_cost   numeric(10,2),
  watch_id    uuid references watches(id),   -- the watch this part was ordered for, if any
  quantity_received integer not null default 0
);

-- ---------- Service ----------

create sequence ticket_number_seq start 1001;

create table service_tickets (
  id                 uuid primary key default gen_random_uuid(),
  ticket_number      integer not null unique default nextval('ticket_number_seq'),
  client_id          uuid not null references clients(id),
  watch_id           uuid not null references watches(id),
  stage              ticket_stage not null default 'intake',
  services_requested text[],      -- battery, full service, crystal, strap, polish, pressure test...
  condition_notes    text,
  accessories_left   text,        -- box, papers, extra links
  technician_notes   text,        -- internal only
  labor_hours        numeric(5,2),
  labor_cost         numeric(10,2) not null default 0,
  discount           numeric(10,2) not null default 0,
  service_summary    text,          -- shown to the client with the estimate
  -- parts cost, total and final amount due come from the ticket_costs view
  diagnostic_fee     numeric(10,2) not null default 0,  -- charged on every ticket
  estimate_amount    numeric(10,2),
  estimate_approved_at timestamptz,
  approved_amount    numeric(10,2),
  deposit            numeric(10,2),
  final_price        numeric(10,2),
  paid               boolean not null default false,
  payment_method     text,
  received_at        timestamptz not null default now(),
  completed_at       timestamptz,
  shipped_at         timestamptz,
  delivered_at       timestamptz,       -- warranty starts here
  warranty_months    integer not null default 6,
  -- shipping (all service is by mail)
  inbound_carrier    text,              -- USPS, UPS, FedEx
  inbound_tracking   text,
  return_address     text not null default '',
  return_carrier     text,
  return_service     text,              -- e.g. USPS Priority, insured
  return_tracking    text,              -- shown to the client with a Track button
  insured_value      numeric(10,2),
  shipping_charge    numeric(10,2),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create table ticket_events (
  id                uuid primary key default gen_random_uuid(),
  ticket_id         uuid not null references service_tickets(id) on delete cascade,
  kind              event_kind not null,
  from_stage        ticket_stage,
  to_stage          ticket_stage,
  body              text,
  visible_to_client boolean not null default true,
  author_id         uuid references profiles(id),
  created_at        timestamptz not null default now()
);

create table ticket_parts (
  id            uuid primary key default gen_random_uuid(),
  ticket_id     uuid not null references service_tickets(id) on delete cascade,
  variant_id    uuid not null references product_variants(id),
  quantity      integer not null check (quantity > 0),
  po_item_id    uuid references po_items(id),   -- set when the part was ordered for this watch
  unit_cost     numeric(10,2),                   -- includes its share of shipping
  price_charged numeric(10,2)
);

create table ticket_photos (
  id          uuid primary key default gen_random_uuid(),
  ticket_id   uuid not null references service_tickets(id) on delete cascade,
  storage_path text not null,
  caption     text,
  phase       text check (phase in ('arrival','in_progress','before_shipping')),
  visible_to_client boolean not null default true,   -- clients see these in their portal
  uploaded_by uuid references profiles(id),
  created_at  timestamptz not null default now()
);

-- ---------- Band sellers (consignment) ----------
create table consignments (
  id          uuid primary key default gen_random_uuid(),
  seller_id   uuid not null references sellers(id),
  given_on    date not null default current_date,
  given_by    uuid references profiles(id),
  status      text not null default 'open' check (status in ('open','closed')),
  notes       text,
  created_at  timestamptz not null default now()
);

create table consignment_items (
  id                 uuid primary key default gen_random_uuid(),
  consignment_id     uuid not null references consignments(id) on delete cascade,
  variant_id         uuid not null references product_variants(id),
  quantity_given     integer not null check (quantity_given > 0),
  consignment_price  numeric(10,2) not null,   -- fixed price the seller owes per band sold
  suggested_retail   numeric(10,2),
  quantity_sold      integer not null default 0,
  quantity_returned  integer not null default 0,
  check (quantity_sold + quantity_returned <= quantity_given)
);

create table seller_sales (
  id                  uuid primary key default gen_random_uuid(),
  seller_id           uuid not null references sellers(id),
  consignment_item_id uuid not null references consignment_items(id),
  quantity            integer not null check (quantity > 0),
  sale_price          numeric(10,2) not null,
  sale_date           date not null default current_date,
  channel             text,           -- in person, Instagram, Whatnot, eBay...
  buyer_name          text,
  status              sale_status not null default 'counted',
  created_at          timestamptz not null default now()
);

create table seller_statements (
  id           uuid primary key default gen_random_uuid(),
  seller_id    uuid not null references sellers(id),
  month        date not null,                 -- first day of the month covered
  bands_sold   integer not null default 0,
  amount_due   numeric(10,2) not null default 0,
  amount_paid  numeric(10,2) not null default 0,
  status       text not null default 'open' check (status in ('open','paid')),
  created_at   timestamptz not null default now(),
  unique (seller_id, month)
);

create table seller_payments (
  id         uuid primary key default gen_random_uuid(),
  seller_id  uuid not null references sellers(id),
  amount     numeric(10,2) not null,
  paid_on    date not null default current_date,
  statement_id uuid references seller_statements(id),
  method     text,
  reference  text,
  note       text,
  created_at timestamptz not null default now()
);

-- ---------- Client money: store credit and payments ----------
create table store_credit_entries (
  id            uuid primary key default gen_random_uuid(),
  client_id     uuid not null references clients(id),
  amount        numeric(10,2) not null,       -- + credit given, - credit used
  reason        text not null check (reason in ('trade_in','goodwill','refund_as_credit','used','adjustment')),
  ticket_id     uuid references service_tickets(id),   -- when credit is used on a repair
  traded_watch_id uuid references watches(id),          -- the watch taken in on a trade
  note          text,
  created_by    uuid references profiles(id),
  created_at    timestamptz not null default now()
);

create table client_payments (
  id         uuid primary key default gen_random_uuid(),
  client_id  uuid not null references clients(id),
  ticket_id  uuid references service_tickets(id),
  amount     numeric(10,2) not null,
  paid_on    date not null default current_date,
  method     text,              -- card, Zelle, PayPal, store credit...
  reference  text,
  created_at timestamptz not null default now()
);

-- ---------- Stock movements (every count change) ----------
create table stock_movements (
  id                  uuid primary key default gen_random_uuid(),
  variant_id          uuid references product_variants(id),
  watch_id            uuid references watches(id),      -- watch sold, or watch a band was put on
  location_id         uuid references locations(id),
  quantity_change     integer not null,
  reason              movement_reason not null,
  ticket_id           uuid references service_tickets(id),
  consignment_item_id uuid references consignment_items(id),
  po_item_id          uuid references po_items(id),
  channel             text,         -- Whatnot, Shopify, in person
  sale_price          numeric(10,2),
  external_order      text,         -- Whatnot or Shopify order number
  scanned             boolean not null default false,   -- recorded by scanning a QR label
  note                text,
  created_by          uuid references profiles(id),
  created_at          timestamptz not null default now(),
  check (variant_id is not null or watch_id is not null)
);

-- ---------- Audit ----------
create table audit_log (
  id         bigserial primary key,
  table_name text not null,
  row_id     text not null,
  action     text not null,
  before     jsonb,
  after      jsonb,
  user_id    uuid,
  created_at timestamptz not null default now()
);

-- ---------- Handy views ----------
create view ticket_costs as
  select t.id as ticket_id, w.watch_code, t.labor_cost,
    coalesce((select sum(tp.quantity * tp.unit_cost) from ticket_parts tp where tp.ticket_id = t.id),0) as parts_cost,
    t.labor_cost + coalesce((select sum(tp.quantity * tp.unit_cost) from ticket_parts tp where tp.ticket_id = t.id),0) as total,
    t.discount,
    t.labor_cost + coalesce((select sum(tp.quantity * tp.unit_cost) from ticket_parts tp where tp.ticket_id = t.id),0) - t.discount as final_amount_due,
    t.paid
  from service_tickets t join watches w on w.id = t.watch_id;

create view low_stock as
  select v.id as variant_id, p.kind, p.brand, p.name, v.sku, v.color, v.size,
         coalesce(sum(s.quantity),0) as on_hand, v.reorder_level
  from product_variants v
  join products p on p.id = v.product_id
  left join stock_levels s on s.variant_id = v.id
  left join locations l on l.id = s.location_id and l.seller_id is null
  where v.active
  group by v.id, p.kind, p.brand, p.name, v.sku, v.color, v.size, v.reorder_level
  having coalesce(sum(s.quantity),0) <= v.reorder_level;

create view client_balances as
  select c.id as client_id, c.client_code, c.full_name,
    coalesce((select sum(amount) from store_credit_entries e where e.client_id = c.id),0) as store_credit,
    coalesce((select sum(coalesce(t.final_price, t.approved_amount, 0) + coalesce(t.shipping_charge,0) + t.diagnostic_fee)
              from service_tickets t where t.client_id = c.id and t.stage <> 'declined'),0) as billed_total,
    coalesce((select sum(amount) from client_payments p where p.client_id = c.id),0) as paid_total
  from clients c;   -- outstanding = billed_total - paid_total

create view seller_balances as
  select s.id as seller_id, s.display_name,
    coalesce((select sum(ci.quantity_given - ci.quantity_sold - ci.quantity_returned)
              from consignment_items ci join consignments c on c.id = ci.consignment_id
              where c.seller_id = s.id),0) as bands_out,
    coalesce((select sum(ss.quantity * ci.consignment_price)
              from seller_sales ss join consignment_items ci on ci.id = ss.consignment_item_id
              where ss.seller_id = s.id and ss.status <> 'disputed'),0) as owed_total,   -- all time
    coalesce((select sum(amount) from seller_payments sp where sp.seller_id = s.id),0) as paid_total
  from sellers s;   -- balance due = owed_total - paid_total

-- Row-level security (summary; full policies written during build):
--   owner: everything. staff: service + inventory counts, no costs.
--   client: only clients/watches/service_tickets/ticket_events(visible)/ticket_photos tied to their profile.
--   seller: only their sellers row, consignments, consignment_items, seller_sales, seller_payments.

-- ---------------------------------------------------------------
-- Sell or recycle submissions (client portal) and owner buying
-- ---------------------------------------------------------------
create type sellin_kind as enum ('sell', 'parts');
create type sellin_stage as enum ('photos_sent', 'offer_made', 'label_sent', 'received', 'paid');
create table sellin_submissions (
  id            uuid primary key default gen_random_uuid(),
  code          text unique,                         -- SI-101
  client_id     uuid not null references clients(id),
  kind          sellin_kind not null,
  description   text not null,                       -- brand, model, what it is
  watch_count   int not null default 1,
  condition     text,                                -- working, not working, incomplete, in pieces
  payout_method text,                                -- store credit, Zelle, PayPal (sell only)
  offer_amount  numeric(10,2),
  stage         sellin_stage not null default 'photos_sent',
  carrier       text,
  tracking      text,
  client_note   text,
  created_at    timestamptz not null default now(),
  paid_at       timestamptz
);
create table sellin_photos (
  id            uuid primary key default gen_random_uuid(),
  submission_id uuid not null references sellin_submissions(id) on delete cascade,
  storage_path  text not null,
  label         text,                                -- front, back, movement
  created_at    timestamptz not null default now()
);
