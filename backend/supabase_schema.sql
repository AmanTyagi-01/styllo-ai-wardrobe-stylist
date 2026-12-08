-- SwipeWardrobe — Supabase / PostgreSQL schema
-- Run this in a Supabase project (SQL Editor, psql, or as a migration).
-- It expects Supabase Auth to be enabled and uses auth.users / auth.uid().
--
-- Conventions:
--   * Every user-owned row carries user_id (profiles use id) tied to auth.users.
--   * Images are stored in Supabase Storage; the database stores object paths,
--     never image bytes and never signed URLs.
--   * RLS is enabled on every table. Authenticated users can only access rows
--     they own. Subscription billing state is written only by the service role
--     (which bypasses RLS) from a verified billing webhook; users can read
--     their own subscription rows but cannot grant themselves Pro.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- updated_at helper
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- profiles — one row per Supabase Auth user
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  email text,
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- user_preferences — style, colour, fit, theme and notification preferences
-- ---------------------------------------------------------------------------
create table if not exists public.user_preferences (
  user_id uuid primary key references auth.users (id) on delete cascade,
  preferred_styles text[] not null default '{}',
  favourite_colours text[] not null default '{}',
  avoided_colours text[] not null default '{}',
  preferred_fits text[] not null default '{}',
  theme_mode text not null default 'system'
    check (theme_mode in ('system', 'light', 'dark')),
  temperature_unit text not null default 'celsius'
    check (temperature_unit in ('celsius', 'fahrenheit')),
  default_location_label text,
  default_location_lat double precision
    check (default_location_lat is null or default_location_lat between -90 and 90),
  default_location_lon double precision
    check (default_location_lon is null or default_location_lon between -180 and 180),
  notifications jsonb not null default '{"daily_outfit": true, "planner_reminders": true, "product_updates": false}'::jsonb,
  extra jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- wardrobe_items — the user's digital wardrobe
-- ---------------------------------------------------------------------------
create table if not exists public.wardrobe_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null check (char_length(btrim(name)) > 0),
  category text not null check (category in (
    'tops', 'shirts', 't_shirts', 'trousers', 'jeans', 'skirts', 'dresses',
    'jackets', 'coats', 'footwear', 'accessories', 'bags', 'other'
  )),
  subcategory text,
  image_path text,
  thumbnail_path text,
  primary_colour text,
  secondary_colours text[] not null default '{}',
  pattern text,
  fit text,
  material text,
  brand text,
  season text not null default 'all_season'
    check (season in ('spring', 'summer', 'autumn', 'winter', 'all_season')),
  occasions text[] not null default '{}',
  style_tags text[] not null default '{}',
  formality smallint check (formality is null or formality between 1 and 5),
  notes text,
  wear_count integer not null default 0 check (wear_count >= 0),
  favourite boolean not null default false,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists wardrobe_items_user_idx
  on public.wardrobe_items (user_id);
create index if not exists wardrobe_items_user_category_idx
  on public.wardrobe_items (user_id, category);
create index if not exists wardrobe_items_user_season_idx
  on public.wardrobe_items (user_id, season);
create index if not exists wardrobe_items_style_tags_gin_idx
  on public.wardrobe_items using gin (style_tags);
create index if not exists wardrobe_items_occasions_gin_idx
  on public.wardrobe_items using gin (occasions);

-- ---------------------------------------------------------------------------
-- outfits — combinations generated, built manually, or created from inspiration
-- ---------------------------------------------------------------------------
create table if not exists public.outfits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(btrim(title)) > 0),
  occasion text,
  style text,
  rationale text,
  climate_note text,
  source text not null default 'manual'
    check (source in ('manual', 'generated', 'ai', 'inspired')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists outfits_user_created_idx
  on public.outfits (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- outfit_items — join table: which garments make up an outfit, and in which slot
-- ---------------------------------------------------------------------------
create table if not exists public.outfit_items (
  outfit_id uuid not null references public.outfits (id) on delete cascade,
  item_id uuid not null references public.wardrobe_items (id) on delete cascade,
  slot text not null check (slot in (
    'top', 'bottom', 'footwear', 'outerwear', 'accessory', 'bag', 'other'
  )),
  position integer not null default 0 check (position >= 0),
  created_at timestamptz not null default now(),
  primary key (outfit_id, item_id, slot)
);

create index if not exists outfit_items_item_idx
  on public.outfit_items (item_id);
create index if not exists outfit_items_outfit_position_idx
  on public.outfit_items (outfit_id, position);

-- ---------------------------------------------------------------------------
-- swipe_interactions — every Discover swipe (left = pass, right = like)
-- ---------------------------------------------------------------------------
create table if not exists public.swipe_interactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  outfit_id uuid not null references public.outfits (id) on delete cascade,
  direction text not null check (direction in ('left', 'right')),
  created_at timestamptz not null default now()
);

create index if not exists swipe_interactions_user_created_idx
  on public.swipe_interactions (user_id, created_at desc);
create index if not exists swipe_interactions_user_outfit_idx
  on public.swipe_interactions (user_id, outfit_id);

-- ---------------------------------------------------------------------------
-- saved_outfits — a dedicated table (rather than a boolean flag on outfits)
-- so a save can carry its own timestamp, folder and note, an outfit can be
-- unsaved without deleting history, and "saved" queries stay a simple,
-- indexable lookup on (user_id, saved_at).
-- ---------------------------------------------------------------------------
create table if not exists public.saved_outfits (
  user_id uuid not null references auth.users (id) on delete cascade,
  outfit_id uuid not null references public.outfits (id) on delete cascade,
  folder text,
  note text,
  saved_at timestamptz not null default now(),
  primary key (user_id, outfit_id)
);

create index if not exists saved_outfits_user_saved_idx
  on public.saved_outfits (user_id, saved_at desc);

-- ---------------------------------------------------------------------------
-- outfit_history — viewed / liked / passed / saved / worn event log
-- ---------------------------------------------------------------------------
create table if not exists public.outfit_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  outfit_id uuid not null references public.outfits (id) on delete cascade,
  event_type text not null check (event_type in (
    'generated', 'viewed', 'liked', 'passed', 'saved', 'unsaved',
    'planned', 'worn', 'removed'
  )),
  worn_on date,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists outfit_history_user_created_idx
  on public.outfit_history (user_id, created_at desc);
create index if not exists outfit_history_user_type_idx
  on public.outfit_history (user_id, event_type);

-- ---------------------------------------------------------------------------
-- calendar_entries — planner: outfit scheduled for a date
-- ---------------------------------------------------------------------------
create table if not exists public.calendar_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  outfit_id uuid references public.outfits (id) on delete set null,
  scheduled_date date not null,
  occasion text,
  notes text,
  status text not null default 'planned'
    check (status in ('planned', 'worn', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists calendar_entries_user_date_idx
  on public.calendar_entries (user_id, scheduled_date);
create unique index if not exists calendar_entries_user_date_outfit_uidx
  on public.calendar_entries (user_id, scheduled_date, outfit_id)
  where outfit_id is not null;

-- ---------------------------------------------------------------------------
-- inspiration_uploads — "Inspired By" reference photos and their analysis
-- ---------------------------------------------------------------------------
create table if not exists public.inspiration_uploads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  image_path text not null,
  description text,
  detected_categories text[] not null default '{}',
  missing_categories text[] not null default '{}',
  analysis jsonb not null default '{}'::jsonb,
  generated_outfit_id uuid references public.outfits (id) on delete set null,
  status text not null default 'uploaded'
    check (status in ('uploaded', 'analyzed', 'outfit_created', 'failed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists inspiration_uploads_user_created_idx
  on public.inspiration_uploads (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- subscriptions — plan/entitlement state. Written by the service role from a
-- verified store/billing webhook; users may only read their own rows.
-- ---------------------------------------------------------------------------
create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  plan text not null default 'free' check (plan in ('free', 'pro')),
  status text not null default 'active' check (status in (
    'active', 'trialing', 'past_due', 'cancelled', 'expired', 'incomplete'
  )),
  provider text not null default 'none'
    check (provider in ('none', 'apple', 'google', 'stripe', 'manual')),
  provider_customer_id text,
  provider_subscription_id text,
  current_period_start timestamptz,
  current_period_end timestamptz,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists subscriptions_user_status_idx
  on public.subscriptions (user_id, status);
create unique index if not exists subscriptions_provider_subscription_uidx
  on public.subscriptions (provider_subscription_id)
  where provider_subscription_id is not null;

-- ---------------------------------------------------------------------------
-- updated_at triggers
-- ---------------------------------------------------------------------------
drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists user_preferences_set_updated_at on public.user_preferences;
create trigger user_preferences_set_updated_at
  before update on public.user_preferences
  for each row execute function public.set_updated_at();

drop trigger if exists wardrobe_items_set_updated_at on public.wardrobe_items;
create trigger wardrobe_items_set_updated_at
  before update on public.wardrobe_items
  for each row execute function public.set_updated_at();

drop trigger if exists outfits_set_updated_at on public.outfits;
create trigger outfits_set_updated_at
  before update on public.outfits
  for each row execute function public.set_updated_at();

drop trigger if exists calendar_entries_set_updated_at on public.calendar_entries;
create trigger calendar_entries_set_updated_at
  before update on public.calendar_entries
  for each row execute function public.set_updated_at();

drop trigger if exists inspiration_uploads_set_updated_at on public.inspiration_uploads;
create trigger inspiration_uploads_set_updated_at
  before update on public.inspiration_uploads
  for each row execute function public.set_updated_at();

drop trigger if exists subscriptions_set_updated_at on public.subscriptions;
create trigger subscriptions_set_updated_at
  before update on public.subscriptions
  for each row execute function public.set_updated_at();

-- ===========================================================================
-- ROW-LEVEL SECURITY
-- ===========================================================================
alter table public.profiles enable row level security;
alter table public.user_preferences enable row level security;
alter table public.wardrobe_items enable row level security;
alter table public.outfits enable row level security;
alter table public.outfit_items enable row level security;
alter table public.swipe_interactions enable row level security;
alter table public.saved_outfits enable row level security;
alter table public.outfit_history enable row level security;
alter table public.calendar_entries enable row level security;
alter table public.inspiration_uploads enable row level security;
alter table public.subscriptions enable row level security;

-- profiles (ownership column is id) -------------------------------------------
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select to authenticated using (auth.uid() = id);
drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (auth.uid() = id);
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);
drop policy if exists "profiles_delete_own" on public.profiles;
create policy "profiles_delete_own" on public.profiles
  for delete to authenticated using (auth.uid() = id);

-- user_preferences ------------------------------------------------------------
drop policy if exists "user_preferences_select_own" on public.user_preferences;
create policy "user_preferences_select_own" on public.user_preferences
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "user_preferences_insert_own" on public.user_preferences;
create policy "user_preferences_insert_own" on public.user_preferences
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "user_preferences_update_own" on public.user_preferences;
create policy "user_preferences_update_own" on public.user_preferences
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "user_preferences_delete_own" on public.user_preferences;
create policy "user_preferences_delete_own" on public.user_preferences
  for delete to authenticated using (auth.uid() = user_id);

-- wardrobe_items ---------------------------------------------------------------
drop policy if exists "wardrobe_items_select_own" on public.wardrobe_items;
create policy "wardrobe_items_select_own" on public.wardrobe_items
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "wardrobe_items_insert_own" on public.wardrobe_items;
create policy "wardrobe_items_insert_own" on public.wardrobe_items
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "wardrobe_items_update_own" on public.wardrobe_items;
create policy "wardrobe_items_update_own" on public.wardrobe_items
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "wardrobe_items_delete_own" on public.wardrobe_items;
create policy "wardrobe_items_delete_own" on public.wardrobe_items
  for delete to authenticated using (auth.uid() = user_id);

-- outfits ----------------------------------------------------------------------
drop policy if exists "outfits_select_own" on public.outfits;
create policy "outfits_select_own" on public.outfits
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "outfits_insert_own" on public.outfits;
create policy "outfits_insert_own" on public.outfits
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "outfits_update_own" on public.outfits;
create policy "outfits_update_own" on public.outfits
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "outfits_delete_own" on public.outfits;
create policy "outfits_delete_own" on public.outfits
  for delete to authenticated using (auth.uid() = user_id);

-- outfit_items (ownership is inherited from the parent outfit, and a garment
-- may only be attached if it also belongs to the same user) -------------------
drop policy if exists "outfit_items_select_own" on public.outfit_items;
create policy "outfit_items_select_own" on public.outfit_items
  for select to authenticated using (
    exists (
      select 1 from public.outfits o
      where o.id = outfit_items.outfit_id and o.user_id = auth.uid()
    )
  );
drop policy if exists "outfit_items_insert_own" on public.outfit_items;
create policy "outfit_items_insert_own" on public.outfit_items
  for insert to authenticated with check (
    exists (
      select 1 from public.outfits o
      where o.id = outfit_items.outfit_id and o.user_id = auth.uid()
    )
    and exists (
      select 1 from public.wardrobe_items w
      where w.id = outfit_items.item_id and w.user_id = auth.uid()
    )
  );
drop policy if exists "outfit_items_update_own" on public.outfit_items;
create policy "outfit_items_update_own" on public.outfit_items
  for update to authenticated
  using (
    exists (
      select 1 from public.outfits o
      where o.id = outfit_items.outfit_id and o.user_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.outfits o
      where o.id = outfit_items.outfit_id and o.user_id = auth.uid()
    )
    and exists (
      select 1 from public.wardrobe_items w
      where w.id = outfit_items.item_id and w.user_id = auth.uid()
    )
  );
drop policy if exists "outfit_items_delete_own" on public.outfit_items;
create policy "outfit_items_delete_own" on public.outfit_items
  for delete to authenticated using (
    exists (
      select 1 from public.outfits o
      where o.id = outfit_items.outfit_id and o.user_id = auth.uid()
    )
  );

-- swipe_interactions ------------------------------------------------------------
drop policy if exists "swipe_interactions_select_own" on public.swipe_interactions;
create policy "swipe_interactions_select_own" on public.swipe_interactions
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "swipe_interactions_insert_own" on public.swipe_interactions;
create policy "swipe_interactions_insert_own" on public.swipe_interactions
  for insert to authenticated with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.outfits o
      where o.id = outfit_id and o.user_id = auth.uid()
    )
  );
drop policy if exists "swipe_interactions_delete_own" on public.swipe_interactions;
create policy "swipe_interactions_delete_own" on public.swipe_interactions
  for delete to authenticated using (auth.uid() = user_id);
-- (No update policy: swipes are an append-only event log. Undo = delete the
-- latest row, or record a new interaction.)

-- saved_outfits ------------------------------------------------------------------
drop policy if exists "saved_outfits_select_own" on public.saved_outfits;
create policy "saved_outfits_select_own" on public.saved_outfits
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "saved_outfits_insert_own" on public.saved_outfits;
create policy "saved_outfits_insert_own" on public.saved_outfits
  for insert to authenticated with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.outfits o
      where o.id = outfit_id and o.user_id = auth.uid()
    )
  );
drop policy if exists "saved_outfits_update_own" on public.saved_outfits;
create policy "saved_outfits_update_own" on public.saved_outfits
  for update to authenticated using (auth.uid() = user_id) with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.outfits o
      where o.id = outfit_id and o.user_id = auth.uid()
    )
  );
drop policy if exists "saved_outfits_delete_own" on public.saved_outfits;
create policy "saved_outfits_delete_own" on public.saved_outfits
  for delete to authenticated using (auth.uid() = user_id);

-- outfit_history -------------------------------------------------------------------
drop policy if exists "outfit_history_select_own" on public.outfit_history;
create policy "outfit_history_select_own" on public.outfit_history
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "outfit_history_insert_own" on public.outfit_history;
create policy "outfit_history_insert_own" on public.outfit_history
  for insert to authenticated with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.outfits o
      where o.id = outfit_id and o.user_id = auth.uid()
    )
  );
drop policy if exists "outfit_history_delete_own" on public.outfit_history;
create policy "outfit_history_delete_own" on public.outfit_history
  for delete to authenticated using (auth.uid() = user_id);

-- calendar_entries ------------------------------------------------------------------
drop policy if exists "calendar_entries_select_own" on public.calendar_entries;
create policy "calendar_entries_select_own" on public.calendar_entries
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "calendar_entries_insert_own" on public.calendar_entries;
create policy "calendar_entries_insert_own" on public.calendar_entries
  for insert to authenticated with check (
    auth.uid() = user_id
    and (
      outfit_id is null
      or exists (
        select 1 from public.outfits o
        where o.id = outfit_id and o.user_id = auth.uid()
      )
    )
  );
drop policy if exists "calendar_entries_update_own" on public.calendar_entries;
create policy "calendar_entries_update_own" on public.calendar_entries
  for update to authenticated using (auth.uid() = user_id) with check (
    auth.uid() = user_id
    and (
      outfit_id is null
      or exists (
        select 1 from public.outfits o
        where o.id = outfit_id and o.user_id = auth.uid()
      )
    )
  );
drop policy if exists "calendar_entries_delete_own" on public.calendar_entries;
create policy "calendar_entries_delete_own" on public.calendar_entries
  for delete to authenticated using (auth.uid() = user_id);

-- inspiration_uploads -----------------------------------------------------------------
drop policy if exists "inspiration_uploads_select_own" on public.inspiration_uploads;
create policy "inspiration_uploads_select_own" on public.inspiration_uploads
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "inspiration_uploads_insert_own" on public.inspiration_uploads;
create policy "inspiration_uploads_insert_own" on public.inspiration_uploads
  for insert to authenticated with check (
    auth.uid() = user_id
    and (
      generated_outfit_id is null
      or exists (
        select 1 from public.outfits o
        where o.id = generated_outfit_id and o.user_id = auth.uid()
      )
    )
  );
drop policy if exists "inspiration_uploads_update_own" on public.inspiration_uploads;
create policy "inspiration_uploads_update_own" on public.inspiration_uploads
  for update to authenticated using (auth.uid() = user_id) with check (
    auth.uid() = user_id
    and (
      generated_outfit_id is null
      or exists (
        select 1 from public.outfits o
        where o.id = generated_outfit_id and o.user_id = auth.uid()
      )
    )
  );
drop policy if exists "inspiration_uploads_delete_own" on public.inspiration_uploads;
create policy "inspiration_uploads_delete_own" on public.inspiration_uploads
  for delete to authenticated using (auth.uid() = user_id);

-- subscriptions ------------------------------------------------------------------------
-- Read-own only for authenticated users. Inserts/updates/deletes are performed
-- by the service role (billing webhook / admin tooling), which bypasses RLS.
-- This deliberately prevents a client from granting itself Pro.
drop policy if exists "subscriptions_select_own" on public.subscriptions;
create policy "subscriptions_select_own" on public.subscriptions
  for select to authenticated using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Grants (RLS still applies; these only open the API surface to signed-in users)
-- ---------------------------------------------------------------------------
grant select, insert, update, delete on
  public.profiles,
  public.user_preferences,
  public.wardrobe_items,
  public.outfits,
  public.outfit_items,
  public.swipe_interactions,
  public.saved_outfits,
  public.outfit_history,
  public.calendar_entries,
  public.inspiration_uploads
to authenticated;

grant select on public.subscriptions to authenticated;
