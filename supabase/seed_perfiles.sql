-- CampoServ — perfiles (UUID verificados contra Auth por correo)
-- Ejecutar en: Supabase → SQL Editor → Run

delete from public.perfiles;

insert into public.perfiles (id, nombre, correo, rol)
values
  ('01a61994-97ac-442a-921a-147ef4dd9bbb', 'Laura Méndez', 'coordinador@sinsa.test', 'COORDINADOR'),
  ('12e55ca4-3e98-46c5-99de-ea3d1d25fa76', 'Miguel Torres', 'tecnico1@sinsa.test', 'TECNICO'),
  ('d79446e6-8ba6-4bf8-9341-5ffc55394902', 'Ana Ruiz', 'tecnico2@sinsa.test', 'TECNICO');
