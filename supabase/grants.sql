-- CampoServ — permisos fuertes (ejecutar completo en SQL Editor)
-- Si algo falla, igual continúa; al final debe haber Success o avisos menores

grant usage on schema public to postgres, anon, authenticated, service_role;

grant all on table public.perfiles to postgres, anon, authenticated, service_role;
grant all on table public.plantas to postgres, anon, authenticated, service_role;
grant all on table public.ordenes to postgres, anon, authenticated, service_role;
grant all on table public.evidencias to postgres, anon, authenticated, service_role;

grant all on all sequences in schema public to postgres, anon, authenticated, service_role;

grant execute on function public.mi_rol() to anon, authenticated, service_role;
grant execute on function public.es_coordinador() to anon, authenticated, service_role;
grant execute on function public.es_tecnico() to anon, authenticated, service_role;

-- Función segura para leer el propio perfil (bypass de dudas con RLS/cliente)
create or replace function public.get_mi_perfil()
returns table (
  id uuid,
  nombre text,
  correo text,
  rol public.rol_usuario
)
language sql
stable
security definer
set search_path = public
as $$
  select p.id, p.nombre, p.correo, p.rol
  from public.perfiles p
  where p.id = auth.uid();
$$;

grant execute on function public.get_mi_perfil() to anon, authenticated, service_role;

-- Comprobación: debe listar permisos
select grantee, privilege_type
from information_schema.role_table_grants
where table_schema = 'public' and table_name = 'perfiles'
order by grantee, privilege_type;
