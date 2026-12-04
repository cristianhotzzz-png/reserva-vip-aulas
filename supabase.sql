-- Execute UMA VEZ em um projeto Supabase independente, no SQL Editor.
-- Não use a chave service_role no navegador. Crie os usuários no Authentication.
begin;
create schema if not exists rv_private;
revoke all on schema rv_private from public, anon, authenticated;
create table public.rv_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('staff','tv'))
);
create table public.rv_board (
  id integer primary key check(id=1),
  revision bigint not null default 0 check(revision>=0),
  payload jsonb not null default '{"students":[],"lessons":[],"blocks":[]}'::jsonb,
  check (jsonb_typeof(payload)='object' and payload ?& array['students','lessons','blocks'] and jsonb_typeof(payload->'students')='array' and jsonb_typeof(payload->'lessons')='array' and jsonb_typeof(payload->'blocks')='array')
);
create table public.rv_tv (
  id integer primary key check(id=1),
  revision bigint not null default 0,
  payload jsonb not null default '{"students":[],"lessons":[],"blocks":[]}'::jsonb
);
insert into public.rv_board(id) values(1);
insert into public.rv_tv(id) values(1);
alter table public.rv_members enable row level security;
alter table public.rv_board enable row level security;
alter table public.rv_tv enable row level security;
revoke all on public.rv_members,public.rv_board,public.rv_tv from anon,authenticated,public;
grant select on public.rv_members to authenticated;
grant select, update(payload,revision) on public.rv_board to authenticated;
grant select on public.rv_tv to authenticated;
create policy rv_own_membership on public.rv_members for select to authenticated using (user_id=(select auth.uid()));
create policy rv_staff_read on public.rv_board for select to authenticated using (exists(select 1 from public.rv_members where user_id=(select auth.uid()) and role='staff'));
create policy rv_staff_write on public.rv_board for update to authenticated using (exists(select 1 from public.rv_members where user_id=(select auth.uid()) and role='staff')) with check (exists(select 1 from public.rv_members where user_id=(select auth.uid()) and role='staff'));
create policy rv_tv_read on public.rv_tv for select to authenticated using (exists(select 1 from public.rv_members where user_id=(select auth.uid()) and role='tv'));
-- O painel da TV recebe apenas data, horário, primeiro nome + inicial, veículo,
-- instrutor e status. Não recebe observações, histórico completo ou cadastros.
-- A tabela é atualizada por trigger em schema não exposto.
create function rv_private.project_tv() returns trigger language plpgsql security definer set search_path='' as $$
declare p jsonb;
begin
  if new.revision <> old.revision + 1 then raise exception 'Revisão inválida'; end if;
  select jsonb_build_object(
    'students',coalesce((select jsonb_agg(jsonb_build_object('id',s->>'id','name',split_part(trim(s->>'name'),' ',1)||case when strpos(trim(s->>'name'),' ')>0 then ' '||left(regexp_replace(trim(s->>'name'),'^.*\s+',''),1)||'.' else '' end)) from jsonb_array_elements(new.payload->'students') s where exists(select 1 from jsonb_array_elements(new.payload->'lessons') l where l->>'student'=s->>'id' and (l->>'date')::date >= (now() at time zone 'America/Sao_Paulo')::date)), '[]'::jsonb),
    'lessons',coalesce((select jsonb_agg(jsonb_build_object('id',l->>'id','student',l->>'student','date',l->>'date','start',l->>'start','end',l->>'end','vehicle',l->>'vehicle','instructor',l->>'instructor','status',l->>'status')) from jsonb_array_elements(new.payload->'lessons') l where (l->>'date')::date >= (now() at time zone 'America/Sao_Paulo')::date),'[]'::jsonb), 'blocks','[]'::jsonb) into p;
  update public.rv_tv set payload=p, revision=new.revision where id=1;
  return new;
end $$;
revoke all on function rv_private.project_tv() from public,anon,authenticated;
create trigger rv_refresh_tv after update on public.rv_board for each row execute function rv_private.project_tv();
commit;
-- Para autorizar cada usuário, após criá-lo em Authentication > Users:
-- insert into public.rv_members(user_id,role) select id,'staff' from auth.users where email='EMAIL_DA_EQUIPE';
-- insert into public.rv_members(user_id,role) select id,'tv' from auth.users where email='EMAIL_DA_TV';
-- Não autorize publicamente contas desconhecidas; desative cadastro livre.
