alter table public.trips
  add column if not exists stop_area text,
  add column if not exists preferences jsonb not null default '[]'::jsonb,
  add column if not exists scheduled_at timestamptz,
  add column if not exists lost_item_reports jsonb not null default '[]'::jsonb;
