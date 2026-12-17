-- Run in Supabase SQL Editor. Replace OWNER_UUID after creating your Auth user.
create extension if not exists pgcrypto;
create table if not exists public.owners (user_id uuid primary key references auth.users(id) on delete cascade);
create table if not exists public.categories (id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id),name text not null,normalized_name text not null,parent_id uuid references public.categories(id) on delete set null,created_at timestamptz default now(),unique(owner_id,normalized_name));
create table if not exists public.knowledge_entries (id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id),title text not null,summary text default '',category_id uuid references public.categories(id) on delete set null,subcategory text default '',language text default 'de',tags text[] not null default '{}',sources jsonb not null default '[]',related_ids uuid[] not null default '{}',personal_notes text default '',transfer_summary text default '',transfer_blocks jsonb not null default '[]',blocks jsonb not null default '[]',learning_status text not null default 'Neu' check(learning_status in ('Neu','In Bearbeitung','Verstanden','Vertieft')),publication_status text not null default 'Draft' check(publication_status in ('Draft','Ready for Review','Published')),favorite boolean not null default false,created_at timestamptz not null default now(),updated_at timestamptz not null default now());
-- Public snapshots are deliberately separate: no personal fields, no private foreign-key joins.
create table if not exists public.published_knowledge (id uuid primary key references public.knowledge_entries(id) on delete cascade,title text not null,summary text not null default '',category_name text not null default '',language text not null default 'de',tags text[] not null default '{}',blocks jsonb not null default '[]',related_titles text[] not null default '{}',published_at timestamptz not null default now());
create index if not exists idx_entries_owner_updated on public.knowledge_entries(owner_id,updated_at desc);
create index if not exists idx_entries_owner_category on public.knowledge_entries(owner_id,category_id);
create index if not exists idx_published_date on public.published_knowledge(published_at desc);
create index if not exists idx_categories_owner on public.categories(owner_id);
create or replace function public.touch_updated() returns trigger language plpgsql set search_path = '' as $$begin new.updated_at=now();return new;end$$;
drop trigger if exists entries_updated on public.knowledge_entries;
create trigger entries_updated before update on public.knowledge_entries for each row execute function public.touch_updated();
create or replace function public.is_owner() returns boolean language sql stable security definer set search_path = '' as $$select exists(select 1 from public.owners where user_id=(select auth.uid()))$$;
revoke all on function public.is_owner() from public;
grant execute on function public.is_owner() to authenticated,anon;
alter table public.owners enable row level security;
alter table public.categories enable row level security;
alter table public.knowledge_entries enable row level security;
alter table public.published_knowledge enable row level security;
-- Owners table has no browser-readable policies; only SQL administrator inserts its single row.
drop policy if exists categories_owner on public.categories;
create policy categories_owner on public.categories for all to authenticated using (owner_id=(select auth.uid()) and (select public.is_owner())) with check (owner_id=(select auth.uid()) and (select public.is_owner()));
drop policy if exists entries_owner on public.knowledge_entries;
create policy entries_owner on public.knowledge_entries for all to authenticated using (owner_id=(select auth.uid()) and (select public.is_owner())) with check (owner_id=(select auth.uid()) and (select public.is_owner()));
drop policy if exists published_read on public.published_knowledge;
create policy published_read on public.published_knowledge for select to anon,authenticated using (true);
-- Publication only through SECURITY DEFINER function. No direct browser writes to public snapshots.
create or replace function public.publish_entry(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare e public.knowledge_entries%rowtype; cname text; titles text[];
begin
 if not public.is_owner() then raise exception 'Not authorized';end if;
 select * into e from public.knowledge_entries where id=p_id and owner_id=auth.uid() for update;
 if not found then raise exception 'Entry not found';end if;
 select coalesce(name,'') into cname from public.categories where id=e.category_id and owner_id=auth.uid();
 select coalesce(array_agg(title),'{}'::text[]) into titles from public.knowledge_entries where id=any(e.related_ids) and owner_id=auth.uid() and publication_status='Published';
 if length(trim(e.transfer_summary))=0 then raise exception 'Transfer summary required';end if;
 insert into public.published_knowledge(id,title,summary,category_name,language,tags,blocks,related_titles,published_at)
 values(e.id,e.title,e.transfer_summary,coalesce(cname,''),e.language,e.tags,e.transfer_blocks,coalesce(titles,'{}'::text[]),now())
 on conflict(id) do update set title=excluded.title,summary=excluded.summary,category_name=excluded.category_name,language=excluded.language,tags=excluded.tags,blocks=excluded.blocks,related_titles=excluded.related_titles,published_at=now();
 update public.knowledge_entries set publication_status='Published' where id=p_id;
end$$;
create or replace function public.unpublish_entry(p_id uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
 if not public.is_owner() then raise exception 'Not authorized';end if;
 if not exists(select 1 from public.knowledge_entries where id=p_id and owner_id=auth.uid()) then raise exception 'Entry not found';end if;
 delete from public.published_knowledge where id=p_id;
 update public.knowledge_entries set publication_status='Draft' where id=p_id;
end$$;
revoke all on function public.publish_entry(uuid) from public;
revoke all on function public.unpublish_entry(uuid) from public;
grant execute on function public.publish_entry(uuid),public.unpublish_entry(uuid) to authenticated;
revoke all on public.owners from anon,authenticated;
revoke insert,update,delete on public.published_knowledge from anon,authenticated;
grant select on public.published_knowledge to anon,authenticated;
grant select,insert,update,delete on public.categories,public.knowledge_entries to authenticated;
-- After registering your one user, execute separately with the real UUID:
-- insert into public.owners(user_id) values ('OWNER_UUID');
