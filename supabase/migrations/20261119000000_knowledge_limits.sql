-- The admin validates these in its server action, but a signed-in browser session (including an
-- anonymous demo visitor) can call the REST API directly, so the same limits are enforced here.
alter table public.knowledge_items
  add constraint knowledge_items_title_length check (char_length(title) between 1 and 200),
  add constraint knowledge_items_body_length check (char_length(body) between 1 and 4000);

-- shortcut: count-then-insert is not serialized, so concurrent inserts can pass the cap by a few rows;
-- it bounds storage, it is not a billing limit. Take a per-bot lock if the exact number ever matters.
create function private.limit_knowledge_items() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if (select count(*) from public.knowledge_items where bot_id = new.bot_id) >= 200 then
    raise exception 'knowledge item limit reached';
  end if;
  return new;
end;
$$;

create trigger knowledge_items_limit
before insert on public.knowledge_items
for each row execute function private.limit_knowledge_items();
