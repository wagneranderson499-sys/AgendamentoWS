-- Execute somente em um projeto NOVO e vazio.
begin;
create table public.profiles(id uuid primary key references auth.users, nome text, telefone text, email text, tipo text default 'cliente');
create table public.ws_admins(id uuid primary key references auth.users);
create table public.barbeiros(id uuid primary key default gen_random_uuid(), nome text not null check(length(nome) between 1 and 100), foto text, ativo boolean not null default true);
create table public.ws_barbeiro_contas(barbeiro_id uuid primary key references public.barbeiros, email text unique not null);
create table public.servicos(id bigint generated always as identity primary key,nome text unique not null,preco numeric not null check(preco>=0));
create table public.agendamentos(id uuid primary key default gen_random_uuid(), usuario_id uuid references auth.users, cliente_nome text not null, cliente_telefone text not null, barbeiro text not null, barbeiro_id uuid not null references public.barbeiros, servico_nome text not null, preco numeric not null, data date not null, horario time not null,status text not null default 'confirmado' check(status in ('confirmado','cancelado','concluido')), token uuid not null, criado_em timestamptz default now());
create table public.bloqueios(id bigint generated always as identity primary key,barbeiro_id uuid not null references public.barbeiros,data date not null,horario time not null,unique(barbeiro_id,data,horario));
create function public.ws_admin() returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.ws_admins where id=auth.uid())$$;
create function public.ws_meu_barbeiro() returns uuid language sql stable security definer set search_path='' as $$select c.barbeiro_id from public.ws_barbeiro_contas c join public.barbeiros b on b.id=c.barbeiro_id join auth.users u on lower(u.email)=c.email where u.id=auth.uid() and u.email_confirmed_at is not null and b.ativo$$;
create function public.ws_adicionar_barbeiro(p_nome text,p_email text) returns uuid language plpgsql security definer set search_path='' as $$declare i uuid; begin if not public.ws_admin() then raise exception 'Acesso negado';end if; insert into public.barbeiros(nome) values(trim(p_nome)) returning id into i; if trim(coalesce(p_email,''))<>'' then insert into public.ws_barbeiro_contas values(i,lower(trim(p_email)));end if;return i;end$$;
create function public.ws_minha_foto(p_foto text) returns void language plpgsql security definer set search_path='' as $$begin if public.ws_meu_barbeiro() is null or length(p_foto)>500000 or p_foto not like 'data:image/jpeg;base64,%' then raise exception 'Foto inválida ou acesso negado';end if;update public.barbeiros set foto=p_foto where id=public.ws_meu_barbeiro();end$$;
create function public.ws_ocupados(p_barbeiro uuid,p_data date) returns table(horario time,status text) language sql stable security definer set search_path='' as $$select a.horario,a.status from public.agendamentos a where a.barbeiro_id=p_barbeiro and a.data=p_data and a.status<>'cancelado'$$;
create function public.ws_bloqueios(p_barbeiro uuid,p_data date) returns table(horario time) language sql stable security definer set search_path='' as $$select b.horario from public.bloqueios b where b.barbeiro_id=p_barbeiro and b.data=p_data$$;
create function public.ws_validar_horario() returns trigger language plpgsql security definer set search_path='' as $$begin
perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(new.barbeiro_id::text||new.data::text,0));
if TG_TABLE_NAME='agendamentos' and to_jsonb(new)->>'status'='cancelado' then return new;end if;
if exists(select 1 from public.agendamentos a where a.barbeiro_id=new.barbeiro_id and a.data=new.data and a.status<>'cancelado' and (TG_TABLE_NAME<>'agendamentos' or a.id::text<>coalesce(to_jsonb(new)->>'id','')) and a.horario<new.horario+interval '40 minutes' and new.horario<a.horario+interval '40 minutes') or exists(select 1 from public.bloqueios b where b.barbeiro_id=new.barbeiro_id and b.data=new.data and (TG_TABLE_NAME<>'bloqueios' or b.id::text<>coalesce(to_jsonb(new)->>'id','')) and b.horario<new.horario+interval '40 minutes' and new.horario<b.horario+interval '40 minutes') then raise exception 'Horário indisponível';end if;return new;end$$;
create trigger ws_agenda_guard before insert or update on public.agendamentos for each row execute function public.ws_validar_horario();
create trigger ws_bloqueio_guard before insert or update on public.bloqueios for each row execute function public.ws_validar_horario();
create function public.ws_reservar(p jsonb) returns uuid language plpgsql security definer set search_path='' as $$declare i uuid; b public.barbeiros; s public.servicos; d date; h time; begin
select * into b from public.barbeiros where id=(p->>'barbeiro_id')::uuid and ativo;select * into s from public.servicos where nome=p->>'servico_nome';d=(p->>'data')::date;h=(p->>'horario')::time;
if b.id is null or s.id is null or d< (now() at time zone 'America/Belem')::date or (d+h)<= (now() at time zone 'America/Belem') or not ((h>=time '09:00' and h<=time '11:20' and extract(epoch from h-time '09:00')::int%2400=0) or (h>=time '14:00' and h<=time '21:20' and extract(epoch from h-time '14:00')::int%2400=0)) or length(trim(p->>'cliente_nome')) not between 2 and 120 or (p->>'cliente_telefone') !~ '^[0-9]{10,13}$' then raise exception 'Dados inválidos';end if;
insert into public.agendamentos(usuario_id,cliente_nome,cliente_telefone,barbeiro,barbeiro_id,servico_nome,preco,data,horario,token) values(auth.uid(),trim(p->>'cliente_nome'),p->>'cliente_telefone',b.nome,b.id,s.nome,s.preco,d,h,(p->>'token')::uuid) returning id into i;return i;end$$;
create function public.ws_cancelar(p_id uuid,p_token uuid) returns boolean language plpgsql security definer set search_path='' as $$begin update public.agendamentos set status='cancelado' where id=p_id and status='confirmado' and (token=p_token or usuario_id=auth.uid());return found;end$$;
alter table public.profiles enable row level security;alter table public.ws_admins enable row level security;alter table public.ws_barbeiro_contas enable row level security;alter table public.barbeiros enable row level security;alter table public.servicos enable row level security;alter table public.agendamentos enable row level security;alter table public.bloqueios enable row level security;
create policy perfil on public.profiles for all to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy barbeiros_publicos on public.barbeiros for select to anon,authenticated using(ativo or public.ws_admin());
create policy barbeiros_admin on public.barbeiros for update to authenticated using(public.ws_admin()) with check(public.ws_admin());
create policy servicos_publicos on public.servicos for select to anon,authenticated using(true);
create policy servicos_admin on public.servicos for update to authenticated using(public.ws_admin()) with check(public.ws_admin());
create policy agenda_leitura on public.agendamentos for select to authenticated using(public.ws_admin() or barbeiro_id=public.ws_meu_barbeiro() or usuario_id=auth.uid());
create policy agenda_admin on public.agendamentos for update to authenticated using(public.ws_admin()) with check(public.ws_admin());
create policy bloqueios_admin on public.bloqueios for all to authenticated using(public.ws_admin()) with check(public.ws_admin());
revoke all on public.ws_admins,public.ws_barbeiro_contas from anon,authenticated;
grant select on public.barbeiros,public.servicos to anon,authenticated;grant update on public.barbeiros,public.servicos to authenticated;grant select,update on public.agendamentos to authenticated;grant select,insert,delete on public.bloqueios to authenticated;grant usage on sequence public.bloqueios_id_seq to authenticated;grant select,insert,update on public.profiles to authenticated;
revoke execute on function public.ws_validar_horario() from public,anon,authenticated;
revoke execute on function public.ws_adicionar_barbeiro(text,text),public.ws_minha_foto(text) from public,anon;grant execute on function public.ws_adicionar_barbeiro(text,text),public.ws_minha_foto(text) to authenticated;
insert into public.barbeiros(nome,foto) values('Wellynson','barbeirohs.jpeg');
insert into public.servicos(nome,preco) values ('Degradê',20),('Navalhado',25),('Barba',20),('Americano',5),('Social',20),('Corte + Barba',35),('Corte moicano',25),('Low fade',25),('Buzz cut',25),('Infantil',25);
commit;
-- Depois de criar usuários confirmados em Authentication > Users:
-- insert into public.ws_admins select id from auth.users where email='EMAIL_ADMIN';
-- insert into public.ws_barbeiro_contas select id,'EMAIL_WELLYNSON' from public.barbeiros where nome='Wellynson';
