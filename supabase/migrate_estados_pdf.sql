-- CampoServ — alinear enum con PDF §7
-- Ciclo: ASIGNADA → EN_SITIO → COMPLETADA (+ CANCELADA solo desde ASIGNADA, HU-18)
--
-- Postgres no permite borrar valores de un enum: se recrea el tipo.
-- Antes hay que quitar políticas (y cualquier dependencia) que lean la columna estado.
-- Ejecutar en: Supabase → SQL Editor → Run (todo de una vez)

begin;

-- ---------------------------------------------------------------------------
-- 0) Dependencias: políticas que referencian ordenes.estado
--    (error 0A000 si se altera el tipo con ellas activas)
-- ---------------------------------------------------------------------------
drop policy if exists "ordenes_update" on public.ordenes;
drop policy if exists "evidencias_insert_tecnico" on public.evidencias;

-- Por si en el proyecto hay políticas extra con el mismo patrón
drop policy if exists "ordenes_update_tecnico" on public.ordenes;
drop policy if exists "ordenes_update_estado" on public.ordenes;

-- Índice sobre estado (se recrea al final; evita fricción al cambiar el tipo)
drop index if exists public.ordenes_estado_idx;

-- No hay vistas ni funciones/triggers que usen estado_orden en este proyecto
-- (generar_folio_orden / set_updated_at no leen estado).

-- ---------------------------------------------------------------------------
-- 1) Datos: PENDIENTE / EN_CAMINO → ASIGNADA
-- ---------------------------------------------------------------------------
update public.ordenes
set estado = 'ASIGNADA'
where estado::text in ('PENDIENTE', 'EN_CAMINO');

-- ---------------------------------------------------------------------------
-- 2) Recrear enum con solo 4 valores
-- ---------------------------------------------------------------------------
alter table public.ordenes alter column estado drop default;

drop type if exists public.estado_orden_pdf;

create type public.estado_orden_pdf as enum (
  'ASIGNADA',
  'EN_SITIO',
  'COMPLETADA',
  'CANCELADA'
);

alter table public.ordenes
  alter column estado type public.estado_orden_pdf
  using estado::text::public.estado_orden_pdf;

drop type public.estado_orden;
alter type public.estado_orden_pdf rename to estado_orden;

alter table public.ordenes
  alter column estado set default 'ASIGNADA'::public.estado_orden;

create index if not exists ordenes_estado_idx on public.ordenes (estado);

-- ---------------------------------------------------------------------------
-- 3) Recrear políticas exactamente como en schema.sql (PDF)
-- ---------------------------------------------------------------------------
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

commit;

-- Verificación (fuera de la transacción: solo lectura)
select enumlabel as estado
from pg_enum
join pg_type on pg_enum.enumtypid = pg_type.oid
where pg_type.typname = 'estado_orden'
order by enumsortorder;
