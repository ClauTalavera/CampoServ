-- CampoServ v1.0 — esquema inicial
-- Zona horaria de referencia del proyecto: America/Chihuahua
-- Ejecutar completo en: Supabase → SQL Editor → New query → Run

-- ---------------------------------------------------------------------------
-- Extensiones
-- ---------------------------------------------------------------------------
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------
do $$ begin
  create type public.rol_usuario as enum ('COORDINADOR', 'TECNICO');
exception when duplicate_object then null;
end $$;

do $$ begin
  -- PDF §7: ASIGNADA → EN_SITIO → COMPLETADA (+ CANCELADA solo desde ASIGNADA, HU-18)
  create type public.estado_orden as enum (
    'ASIGNADA',
    'EN_SITIO',
    'COMPLETADA',
    'CANCELADA'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.etiqueta_evidencia as enum ('ANTES', 'DESPUES');
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------------
-- Perfiles (1 fila por usuario de Auth; el rol se asigna aquí, no en una pantalla)
-- ---------------------------------------------------------------------------
create table if not exists public.perfiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nombre text not null,
  correo text not null unique,
  rol public.rol_usuario not null,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Plantas
-- ---------------------------------------------------------------------------
create table if not exists public.plantas (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  cliente text not null,
  correo_contacto text not null,
  direccion text not null,
  latitud double precision not null,
  longitud double precision not null,
  geocerca_metros integer not null default 150 check (geocerca_metros = 150),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Órdenes de servicio
-- ---------------------------------------------------------------------------
create table if not exists public.ordenes (
  id uuid primary key default gen_random_uuid(),
  folio text not null unique,
  planta_id uuid not null references public.plantas (id),
  tecnico_id uuid not null references public.perfiles (id),
  descripcion text not null,
  fecha_programada date not null,
  estado public.estado_orden not null default 'ASIGNADA',

  -- Pronóstico (Open-Meteo); si falla la API, pronostico_disponible = false
  temp_max_c double precision,
  temp_min_c double precision,
  probabilidad_lluvia integer,
  pronostico_disponible boolean not null default false,

  -- Check-in
  hora_llegada timestamptz,
  lat_llegada double precision,
  lng_llegada double precision,

  -- Cierre
  hora_cierre timestamptz,
  notas text,

  -- Reporte por correo
  reporte_enviado_at timestamptz,
  motivo_cancelacion text,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint ordenes_checkin_completo check (
    (hora_llegada is null and lat_llegada is null and lng_llegada is null)
    or (hora_llegada is not null and lat_llegada is not null and lng_llegada is not null)
  )
);

create index if not exists ordenes_tecnico_id_idx on public.ordenes (tecnico_id);
create index if not exists ordenes_planta_id_idx on public.ordenes (planta_id);
create index if not exists ordenes_estado_idx on public.ordenes (estado);
create index if not exists ordenes_fecha_programada_idx on public.ordenes (fecha_programada);

-- ---------------------------------------------------------------------------
-- Evidencias (fotos Antes / Después)
-- ---------------------------------------------------------------------------
create table if not exists public.evidencias (
  id uuid primary key default gen_random_uuid(),
  orden_id uuid not null references public.ordenes (id) on delete cascade,
  etiqueta public.etiqueta_evidencia not null,
  storage_path text not null,
  created_at timestamptz not null default now(),
  unique (orden_id, etiqueta)
);

create index if not exists evidencias_orden_id_idx on public.evidencias (orden_id);

-- ---------------------------------------------------------------------------
-- Helpers de rol (security definer para usar en políticas RLS)
-- ---------------------------------------------------------------------------
create or replace function public.mi_rol()
returns public.rol_usuario
language sql
stable
security definer
set search_path = public
as $$
  select rol from public.perfiles where id = auth.uid();
$$;

create or replace function public.es_coordinador()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid() and rol = 'COORDINADOR'
  );
$$;

create or replace function public.es_tecnico()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid() and rol = 'TECNICO'
  );
$$;

-- updated_at automático
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists plantas_set_updated_at on public.plantas;
create trigger plantas_set_updated_at
before update on public.plantas
for each row execute function public.set_updated_at();

drop trigger if exists ordenes_set_updated_at on public.ordenes;
create trigger ordenes_set_updated_at
before update on public.ordenes
for each row execute function public.set_updated_at();

-- Folio automático: CS-YYYYMMDD-XXXX
create or replace function public.generar_folio_orden()
returns trigger
language plpgsql
as $$
declare
  seq int;
  fecha text;
begin
  if new.folio is null or new.folio = '' then
    fecha := to_char(timezone('America/Chihuahua', now()), 'YYYYMMDD');
    select coalesce(max(
      nullif(regexp_replace(folio, '^CS-[0-9]{8}-', ''), '')::int
    ), 0) + 1
    into seq
    from public.ordenes
    where folio like 'CS-' || fecha || '-%';

    new.folio := 'CS-' || fecha || '-' || lpad(seq::text, 4, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists ordenes_generar_folio on public.ordenes;
create trigger ordenes_generar_folio
before insert on public.ordenes
for each row execute function public.generar_folio_orden();

-- ---------------------------------------------------------------------------
-- Permisos de tabla (sin esto: "permission denied for table ...")
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on table public.perfiles to authenticated;
grant select, insert, update, delete on table public.plantas to authenticated;
grant select, insert, update, delete on table public.ordenes to authenticated;
grant select, insert, update, delete on table public.evidencias to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on function public.mi_rol() to authenticated;
grant execute on function public.es_coordinador() to authenticated;
grant execute on function public.es_tecnico() to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.perfiles enable row level security;
alter table public.plantas enable row level security;
alter table public.ordenes enable row level security;
alter table public.evidencias enable row level security;

-- Perfiles
drop policy if exists "perfiles_select_propio_o_coordinador" on public.perfiles;
create policy "perfiles_select_propio_o_coordinador"
on public.perfiles for select
to authenticated
using (
  id = auth.uid()
  or public.es_coordinador()
);

-- Un técnico puede ver otros técnicos? Coordinador necesita listar técnicos al asignar.
-- Solo coordinador ve todos; técnico solo el suyo (arriba). Coordinador también:
drop policy if exists "perfiles_select_tecnicos_para_coordinador" on public.perfiles;
-- Cubierto por es_coordinador() en la política anterior.

drop policy if exists "perfiles_update_propio_nombre" on public.perfiles;
create policy "perfiles_update_propio_nombre"
on public.perfiles for update
to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- Plantas: coordinador todo; técnico solo plantas de sus órdenes
drop policy if exists "plantas_select" on public.plantas;
create policy "plantas_select"
on public.plantas for select
to authenticated
using (
  public.es_coordinador()
  or exists (
    select 1 from public.ordenes o
    where o.planta_id = plantas.id
      and o.tecnico_id = auth.uid()
  )
);

drop policy if exists "plantas_insert_coordinador" on public.plantas;
create policy "plantas_insert_coordinador"
on public.plantas for insert
to authenticated
with check (public.es_coordinador());

drop policy if exists "plantas_update_coordinador" on public.plantas;
create policy "plantas_update_coordinador"
on public.plantas for update
to authenticated
using (public.es_coordinador())
with check (public.es_coordinador());

drop policy if exists "plantas_delete_coordinador" on public.plantas;
create policy "plantas_delete_coordinador"
on public.plantas for delete
to authenticated
using (public.es_coordinador());

-- Órdenes
drop policy if exists "ordenes_select" on public.ordenes;
create policy "ordenes_select"
on public.ordenes for select
to authenticated
using (
  public.es_coordinador()
  or tecnico_id = auth.uid()
);

drop policy if exists "ordenes_insert_coordinador" on public.ordenes;
create policy "ordenes_insert_coordinador"
on public.ordenes for insert
to authenticated
with check (public.es_coordinador());

drop policy if exists "ordenes_update" on public.ordenes;
create policy "ordenes_update"
on public.ordenes for update
to authenticated
using (
  public.es_coordinador()
  or (tecnico_id = auth.uid() and estado in ('ASIGNADA', 'EN_SITIO'))
)
with check (
  public.es_coordinador()
  or tecnico_id = auth.uid()
);

-- Evidencias
drop policy if exists "evidencias_select" on public.evidencias;
create policy "evidencias_select"
on public.evidencias for select
to authenticated
using (
  public.es_coordinador()
  or exists (
    select 1 from public.ordenes o
    where o.id = evidencias.orden_id
      and o.tecnico_id = auth.uid()
  )
);

drop policy if exists "evidencias_insert_tecnico" on public.evidencias;
create policy "evidencias_insert_tecnico"
on public.evidencias for insert
to authenticated
with check (
  exists (
    select 1 from public.ordenes o
    where o.id = orden_id
      and o.tecnico_id = auth.uid()
      and o.estado = 'EN_SITIO'
  )
  or public.es_coordinador()
);

-- ---------------------------------------------------------------------------
-- Storage: bucket de evidencias (ruta: {orden_id}/antes.jpg)
-- Políticas completas también en supabase/storage_evidencias.sql
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'evidencias',
  'evidencias',
  false,
  5242880,
  array['image/jpeg', 'image/jpg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

drop policy if exists "evidencias_storage_select" on storage.objects;
create policy "evidencias_storage_select"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1 from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

drop policy if exists "evidencias_storage_insert" on storage.objects;
create policy "evidencias_storage_insert"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1 from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

drop policy if exists "evidencias_storage_update" on storage.objects;
create policy "evidencias_storage_update"
on storage.objects for update
to authenticated
using (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1 from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
        and o.id::text = (storage.foldername(name))[1]
    )
  )
)
with check (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1 from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

drop policy if exists "evidencias_update_tecnico" on public.evidencias;
create policy "evidencias_update_tecnico"
on public.evidencias for update
to authenticated
using (
  public.es_coordinador()
  or exists (
    select 1 from public.ordenes o
    where o.id = evidencias.orden_id
      and o.tecnico_id = auth.uid()
      and o.estado = 'EN_SITIO'
  )
)
with check (
  public.es_coordinador()
  or exists (
    select 1 from public.ordenes o
    where o.id = evidencias.orden_id
      and o.tecnico_id = auth.uid()
      and o.estado = 'EN_SITIO'
  )
);

-- ---------------------------------------------------------------------------
-- Realtime (tablero web sin recargar)
-- ---------------------------------------------------------------------------
alter table public.ordenes replica identity full;

do $$
begin
  begin
    alter publication supabase_realtime add table public.ordenes;
  exception when duplicate_object then
    null;
  end;
end $$;
