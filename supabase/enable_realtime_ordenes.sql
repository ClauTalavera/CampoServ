-- CampoServ — HU-11: Realtime en public.ordenes
-- Ejecutar en: Supabase → SQL Editor → Run
-- Idempotente: se puede correr más de una vez.

-- Necesario para que los eventos UPDATE traigan la fila completa
alter table public.ordenes replica identity full;

-- Agregar la tabla a la publicación de Realtime (si ya está, no falla)
do $$
begin
  begin
    alter publication supabase_realtime add table public.ordenes;
  exception
    when duplicate_object then
      null;
    when undefined_object then
      raise notice 'No existe la publication supabase_realtime. Activa Realtime en el Dashboard.';
  end;
end $$;

-- Comprobación: debe aparecer public.ordenes
select schemaname, tablename
from pg_publication_tables
where pubname = 'supabase_realtime'
order by schemaname, tablename;
