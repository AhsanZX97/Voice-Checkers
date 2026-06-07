-- Voice Checkers — Phase 4 database schema
-- Apply in the Supabase SQL editor or via `supabase db push`.

-- ------------------------------------------------------------------ --
-- Profiles (one row per anonymous user)
-- ------------------------------------------------------------------ --
create table if not exists profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  display_name  text        not null,
  created_at    timestamptz not null default now()
);

-- ------------------------------------------------------------------ --
-- Matchmaking queue
-- ------------------------------------------------------------------ --
create table if not exists matchmaking_queue (
  id          uuid        primary key default gen_random_uuid(),
  player_id   uuid        not null references auth.users(id) on delete cascade,
  player_name text        not null,
  status      text        not null default 'waiting'
                check (status in ('waiting', 'matched', 'cancelled')),
  created_at  timestamptz not null default now()
);

-- ------------------------------------------------------------------ --
-- Matches
-- ------------------------------------------------------------------ --
create table if not exists matches (
  id                uuid        primary key default gen_random_uuid(),
  red_player_id     uuid        not null references auth.users(id),
  black_player_id   uuid        not null references auth.users(id),
  red_player_name   text        not null,
  black_player_name text        not null,
  -- Serialised board: 64-element JSON array from GameStateCodec.encodeBoard()
  board_json        text        not null,
  -- Maps to GameStatus.name (e.g. 'redToMove', 'blackToMove', 'redWins', …)
  game_status       text        not null default 'redToMove',
  half_move_clock   integer     not null default 0,
  -- JSON-encoded Move from GameStateCodec.encodeMove(); null until first move
  last_move_json    text,
  -- Terminal state: active | red_resigned | black_resigned
  match_status      text        not null default 'active'
                check (match_status in ('active', 'red_resigned', 'black_resigned')),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

-- Full replica identity required for Realtime row-level filters.
alter table matches  replica identity full;
alter table matchmaking_queue replica identity full;

-- Enable Realtime for these tables.
alter publication supabase_realtime add table matches;
alter publication supabase_realtime add table matchmaking_queue;

-- ------------------------------------------------------------------ --
-- Row-Level Security
-- ------------------------------------------------------------------ --
alter table profiles         enable row level security;
alter table matchmaking_queue enable row level security;
alter table matches           enable row level security;

-- Profiles: each user manages their own row.
create policy "profiles_select_own" on profiles
  for select using (auth.uid() = id);
create policy "profiles_insert_own" on profiles
  for insert with check (auth.uid() = id);
create policy "profiles_update_own" on profiles
  for update using (auth.uid() = id);

-- Matchmaking queue: anyone can read/update (needed to claim entries).
create policy "queue_select_all" on matchmaking_queue
  for select using (true);
create policy "queue_insert_own" on matchmaking_queue
  for insert with check (auth.uid() = player_id);
create policy "queue_update_all" on matchmaking_queue
  for update using (true);

-- Matches: only the two players can read or write.
create policy "matches_select_players" on matches
  for select using (
    auth.uid() = red_player_id or auth.uid() = black_player_id
  );
create policy "matches_insert_any" on matches
  for insert with check (true);
create policy "matches_update_players" on matches
  for update using (
    auth.uid() = red_player_id or auth.uid() = black_player_id
  );
