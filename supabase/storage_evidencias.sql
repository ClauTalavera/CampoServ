-- CampoServ — bucket + políticas Storage para evidencias (HU-09)
-- Ejecutar en: Supabase → SQL Editor → Run
-- Idempotente.

-- 1) Bucket privado
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'evidencias',
  'evidencias',
  false,
  5242880, -- 5 MB
  array['image/jpeg', 'image/jpg', 'image/png', 'image/webp']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- 2) Políticas Storage (ruta: {orden_id}/antes.jpg | despues.jpg)
drop policy if exists "evidencias_storage_select" on storage.objects;
drop policy if exists "evidencias_storage_insert" on storage.objects;
drop policy if exists "evidencias_storage_update" on storage.objects;
drop policy if exists "evidencias_storage_delete" on storage.objects;

create policy "evidencias_storage_select"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1
      from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

create policy "evidencias_storage_insert"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1
      from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

-- Necesaria para upload con upsert: true
create policy "evidencias_storage_update"
on storage.objects for update
to authenticated
using (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1
      from public.ordenes o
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
      select 1
      from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

create policy "evidencias_storage_delete"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'evidencias'
  and (
    public.es_coordinador()
    or exists (
      select 1
      from public.ordenes o
      where o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
        and o.id::text = (storage.foldername(name))[1]
    )
  )
);

-- 3) Tabla public.evidencias: UPDATE para reintentos / upsert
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

-- Verificar
select id, name, public, file_size_limit
from storage.buckets
where id = 'evidencias';

select policyname, cmd
from pg_policies
where schemaname = 'storage' and tablename = 'objects'
  and policyname like 'evidencias_storage%'
order by policyname;
