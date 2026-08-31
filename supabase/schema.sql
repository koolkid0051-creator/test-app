create extension if not exists pgcrypto;

create table if not exists customers (
  id uuid primary key default gen_random_uuid(),
  code text unique,
  name text not null,
  phone text,
  email text,
  address text,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists projects (
  id text primary key, -- VD: CAHA-2026-001
  name text not null,
  customer_id uuid references customers(id),
  address text,
  status text not null default 'PLANNING'
    check (status in ('NEW','PLANNING','APPROVAL','CONSTRUCTION','ACCEPTANCE','SETTLEMENT','WARRANTY','COMPLETED')),
  start_date date,
  end_date date,
  contract_value numeric(18,2) not null default 0,
  progress_plan numeric(5,2) not null default 0,
  progress_actual numeric(5,2) not null default 0,
  onedrive_folder_id text,
  onedrive_folder_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists contracts (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  contract_no text,
  signed_date date,
  pre_vat_value numeric(18,2) default 0,
  vat_rate numeric(5,2) default 0,
  total_value numeric(18,2) default 0,
  onedrive_item_id text,
  created_at timestamptz not null default now()
);

create table if not exists contract_payment_terms (
  id uuid primary key default gen_random_uuid(),
  contract_id uuid not null references contracts(id) on delete cascade,
  installment_no integer not null,
  description text not null,
  percent numeric(6,3),
  amount numeric(18,2) not null default 0,
  due_date date,
  status text not null default 'PENDING'
);

create table if not exists boq_items (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  parent_id uuid references boq_items(id),
  code text,
  system_code text,
  description text not null,
  unit text,
  contract_qty numeric(18,4) default 0,
  contract_unit_price numeric(18,2) default 0,
  budget_unit_cost numeric(18,2) default 0,
  actual_qty numeric(18,4) default 0,
  accepted_qty numeric(18,4) default 0,
  actual_cost numeric(18,2) default 0,
  sort_order integer default 0
);

create table if not exists budgets (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  revision text not null default 'R00',
  is_baseline boolean not null default false,
  status text not null default 'DRAFT',
  note text,
  created_at timestamptz not null default now()
);

create table if not exists budget_items (
  id uuid primary key default gen_random_uuid(),
  budget_id uuid not null references budgets(id) on delete cascade,
  boq_item_id uuid references boq_items(id),
  cost_type text not null,
  planned_amount numeric(18,2) not null default 0
);

create table if not exists tasks (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  parent_id uuid references tasks(id),
  code text,
  name text not null,
  start_date date,
  end_date date,
  baseline_percent numeric(5,2) default 0,
  actual_percent numeric(5,2) default 0,
  status text not null default 'TODO'
);

create table if not exists daily_logs (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  log_date date not null,
  task_id uuid references tasks(id),
  boq_item_id uuid references boq_items(id),
  area text,
  manpower integer default 0,
  quantity numeric(18,4),
  description text,
  issues text,
  created_at timestamptz not null default now()
);

create table if not exists actual_costs (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  boq_item_id uuid references boq_items(id),
  cost_type text not null,
  supplier_id uuid,
  cost_date date not null,
  description text,
  quantity numeric(18,4),
  unit_cost numeric(18,2),
  amount numeric(18,2) not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists receipts (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  received_date date not null,
  amount numeric(18,2) not null,
  payment_term_id uuid references contract_payment_terms(id),
  note text,
  created_at timestamptz not null default now()
);

create table if not exists documents (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  task_id uuid references tasks(id),
  boq_item_id uuid references boq_items(id),
  document_type text not null,
  document_code text,
  file_name text not null,
  revision text not null default 'R00',
  status text not null default 'DRAFT',
  onedrive_item_id text not null,
  onedrive_web_url text,
  file_size bigint,
  created_at timestamptz not null default now()
);

create index if not exists idx_boq_project on boq_items(project_id);
create index if not exists idx_tasks_project on tasks(project_id);
create index if not exists idx_logs_project_date on daily_logs(project_id, log_date desc);
create index if not exists idx_costs_project_date on actual_costs(project_id, cost_date desc);
create index if not exists idx_docs_project on documents(project_id);

alter table customers enable row level security;
alter table projects enable row level security;
alter table contracts enable row level security;
alter table contract_payment_terms enable row level security;
alter table boq_items enable row level security;
alter table budgets enable row level security;
alter table budget_items enable row level security;
alter table tasks enable row level security;
alter table daily_logs enable row level security;
alter table actual_costs enable row level security;
alter table receipts enable row level security;
alter table documents enable row level security;

-- V1: mọi user đã đăng nhập được đọc dữ liệu. Sau đó sẽ thay bằng company_id + role.
do $$
declare t text;
begin
  foreach t in array array['customers','projects','contracts','contract_payment_terms','boq_items','budgets','budget_items','tasks','daily_logs','actual_costs','receipts','documents']
  loop
    execute format('drop policy if exists authenticated_read on %I', t);
    execute format('create policy authenticated_read on %I for select to authenticated using (true)', t);
  end loop;
end $$;

-- V1 single-admin: user đã xác thực được phép ghi dữ liệu.
-- Khi có thêm nhân sự sẽ thay policy này bằng role/company_id cụ thể.
do $$
declare t text;
begin
  foreach t in array array['customers','projects','contracts','contract_payment_terms','boq_items','budgets','budget_items','tasks','daily_logs','actual_costs','receipts','documents']
  loop
    execute format('drop policy if exists authenticated_insert on %I', t);
    execute format('drop policy if exists authenticated_update on %I', t);
    execute format('drop policy if exists authenticated_delete on %I', t);
    execute format('create policy authenticated_insert on %I for insert to authenticated with check (true)', t);
    execute format('create policy authenticated_update on %I for update to authenticated using (true) with check (true)', t);
    execute format('create policy authenticated_delete on %I for delete to authenticated using (true)', t);
  end loop;
end $$;

-- V1.3: indexes for cost control / budget revisions
create index if not exists idx_budget_project_created on budgets(project_id, created_at desc);
create index if not exists idx_budget_items_budget on budget_items(budget_id);
create index if not exists idx_actual_costs_boq on actual_costs(boq_item_id);

-- V1.4: Nhà cung cấp + đơn mua hàng / committed cost
create table if not exists suppliers (
  id uuid primary key default gen_random_uuid(),
  code text unique,
  name text not null,
  phone text,
  email text,
  tax_code text,
  address text,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists purchase_orders (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  supplier_id uuid references suppliers(id),
  po_no text not null,
  po_date date not null default current_date,
  expected_delivery_date date,
  status text not null default 'DRAFT'
    check (status in ('DRAFT','APPROVED','ORDERED','PARTIAL','RECEIVED','CANCELLED')),
  note text,
  onedrive_item_id text,
  created_at timestamptz not null default now(),
  unique(project_id, po_no)
);

create table if not exists purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  purchase_order_id uuid not null references purchase_orders(id) on delete cascade,
  boq_item_id uuid references boq_items(id),
  description text not null,
  unit text,
  quantity numeric(18,4) not null default 0,
  unit_price numeric(18,2) not null default 0,
  received_qty numeric(18,4) not null default 0,
  created_at timestamptz not null default now()
);

alter table actual_costs add column if not exists purchase_order_id uuid references purchase_orders(id);

create index if not exists idx_po_project on purchase_orders(project_id, po_date desc);
create index if not exists idx_po_supplier on purchase_orders(supplier_id);
create index if not exists idx_po_items_po on purchase_order_items(purchase_order_id);
create index if not exists idx_po_items_boq on purchase_order_items(boq_item_id);

alter table suppliers enable row level security;
alter table purchase_orders enable row level security;
alter table purchase_order_items enable row level security;

do $$
declare t text;
begin
  foreach t in array array['suppliers','purchase_orders','purchase_order_items']
  loop
    execute format('drop policy if exists authenticated_read on %I', t);
    execute format('drop policy if exists authenticated_insert on %I', t);
    execute format('drop policy if exists authenticated_update on %I', t);
    execute format('drop policy if exists authenticated_delete on %I', t);
    execute format('create policy authenticated_read on %I for select to authenticated using (true)', t);
    execute format('create policy authenticated_insert on %I for insert to authenticated with check (true)', t);
    execute format('create policy authenticated_update on %I for update to authenticated using (true) with check (true)', t);
    execute format('create policy authenticated_delete on %I for delete to authenticated using (true)', t);
  end loop;
end $$;

-- Bật Realtime cho các bảng vận hành chính. Khối DO giúp script chạy lại an toàn.
do $$
declare t text;
begin
  foreach t in array array[
    'projects','customers','contracts','contract_payment_terms','receipts','boq_items',
    'budgets','budget_items','actual_costs','tasks','daily_logs','documents',
    'suppliers','purchase_orders','purchase_order_items'
  ]
  loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table %I', t);
    end if;
  end loop;
end $$;

-- V1.5: Nhật ký hiện trường + ảnh minh chứng
alter table documents add column if not exists daily_log_id uuid references daily_logs(id) on delete set null;
create index if not exists idx_docs_daily_log on documents(daily_log_id);

-- Trạng thái task V1.5
alter table tasks drop constraint if exists tasks_status_check;
alter table tasks add constraint tasks_status_check check (status in ('TODO','DOING','BLOCKED','DONE'));

-- V1.6: CDE / approval workflow + quality / commissioning / warranty
alter table documents add column if not exists approval_note text;

create table if not exists document_approvals (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references documents(id) on delete cascade,
  status text not null check (status in ('DRAFT','SUBMITTED','REVISE','APPROVED','REJECTED')),
  note text,
  created_at timestamptz not null default now()
);

create table if not exists quality_records (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  type text not null,
  code text,
  title text not null,
  area text,
  result text not null default 'PENDING' check (result in ('PENDING','PASS','FAIL')),
  inspected_date date,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists warranty_tickets (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  title text not null,
  equipment_ref text,
  reported_date date,
  status text not null default 'OPEN' check (status in ('OPEN','IN_PROGRESS','WAITING_PART','RESOLVED','CLOSED')),
  note text,
  created_at timestamptz not null default now()
);

create index if not exists idx_doc_approvals_doc on document_approvals(document_id,created_at desc);
create index if not exists idx_quality_project on quality_records(project_id,created_at desc);
create index if not exists idx_warranty_project on warranty_tickets(project_id,created_at desc);

alter table document_approvals enable row level security;
alter table quality_records enable row level security;
alter table warranty_tickets enable row level security;

do $$
declare t text;
begin
  foreach t in array array['document_approvals','quality_records','warranty_tickets']
  loop
    execute format('drop policy if exists authenticated_read on %I', t);
    execute format('drop policy if exists authenticated_insert on %I', t);
    execute format('drop policy if exists authenticated_update on %I', t);
    execute format('drop policy if exists authenticated_delete on %I', t);
    execute format('create policy authenticated_read on %I for select to authenticated using (true)', t);
    execute format('create policy authenticated_insert on %I for insert to authenticated with check (true)', t);
    execute format('create policy authenticated_update on %I for update to authenticated using (true) with check (true)', t);
    execute format('create policy authenticated_delete on %I for delete to authenticated using (true)', t);
  end loop;
end $$;

do $$
declare t text;
begin
  foreach t in array array['document_approvals','quality_records','warranty_tickets']
  loop
    if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename=t) then
      execute format('alter publication supabase_realtime add table %I', t);
    end if;
  end loop;
end $$;

-- V1.7: Equipment register HVAC
create table if not exists equipment (
  id uuid primary key default gen_random_uuid(),
  project_id text not null references projects(id) on delete cascade,
  code text not null,
  equipment_type text not null,
  brand text,
  model text,
  serial_no text,
  area text,
  install_date date,
  warranty_end_date date,
  status text not null default 'PLANNED' check (status in ('PLANNED','DELIVERED','INSTALLED','COMMISSIONED','HANDED_OVER')),
  created_at timestamptz not null default now(),
  unique(project_id,code)
);
create index if not exists idx_equipment_project on equipment(project_id,code);
alter table equipment enable row level security;
drop policy if exists authenticated_read on equipment;
drop policy if exists authenticated_insert on equipment;
drop policy if exists authenticated_update on equipment;
drop policy if exists authenticated_delete on equipment;
create policy authenticated_read on equipment for select to authenticated using (true);
create policy authenticated_insert on equipment for insert to authenticated with check (true);
create policy authenticated_update on equipment for update to authenticated using (true) with check (true);
create policy authenticated_delete on equipment for delete to authenticated using (true);
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='equipment') then
    alter publication supabase_realtime add table equipment;
  end if;
end $$;


-- V1.8: Phát sinh + đóng dự án / quyết toán
create table if not exists variations (
  id uuid primary key default gen_random_uuid(), project_id text not null references projects(id) on delete cascade,
  code text not null, title text not null, description text, amount numeric(18,2) not null default 0,
  cost_impact numeric(18,2) not null default 0, status text not null default 'PROPOSED'
    check(status in ('PROPOSED','SUBMITTED','APPROVED','REJECTED','CANCELLED')),
  submitted_date date, approved_date date, created_at timestamptz not null default now(), unique(project_id,code)
);
create table if not exists project_closures (
  project_id text primary key references projects(id) on delete cascade,
  acceptance_complete boolean not null default false, documents_complete boolean not null default false,
  financial_complete boolean not null default false, equipment_complete boolean not null default false,
  handover_date date, settlement_value numeric(18,2) not null default 0, retention_value numeric(18,2) not null default 0,
  note text, updated_at timestamptz not null default now()
);
create index if not exists idx_variations_project on variations(project_id,created_at desc);
alter table variations enable row level security; alter table project_closures enable row level security;
do $$ declare t text; begin foreach t in array array['variations','project_closures'] loop
 execute format('drop policy if exists authenticated_read on %I',t); execute format('drop policy if exists authenticated_insert on %I',t);
 execute format('drop policy if exists authenticated_update on %I',t); execute format('drop policy if exists authenticated_delete on %I',t);
 execute format('create policy authenticated_read on %I for select to authenticated using (true)',t);
 execute format('create policy authenticated_insert on %I for insert to authenticated with check (true)',t);
 execute format('create policy authenticated_update on %I for update to authenticated using (true) with check (true)',t);
 execute format('create policy authenticated_delete on %I for delete to authenticated using (true)',t);
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename=t) then execute format('alter publication supabase_realtime add table %I',t); end if;
 end loop; end $$;
