-- CampoServ — datos de prueba para entrega (idempotente)
-- Orden: 1) migrate_estados_pdf.sql  2) este archivo (seed_demo.sql)
-- Ejecutar en: Supabase → SQL Editor → New query → pegar todo → Run
-- Si lo corres dos veces, borra el seed anterior (folios SEED-*) y lo recrea (no duplica).
--
-- Estados PDF §7 (4): ASIGNADA | EN_SITIO | COMPLETADA | CANCELADA — 2 órdenes de cada una.
-- Ciclo: ASIGNADA → EN_SITIO → COMPLETADA; CANCELADA solo desde ASIGNADA (HU-18).
-- La orden nace en ASIGNADA.
--
-- Coordenadas: Nominatim (mismo servicio que el botón «Ubicar») + lat/lng del requerimiento.
-- Rango ciudad Chihuahua exigido: lat 28.55–28.80, lng -106.20–-105.95
-- Verificación al final del script: ninguna planta seed quedó fuera de rango.
--
-- Teléfonos ficticios (el esquema NO tiene columna teléfono; quedan documentados aquí):
--   Ford / Roberto Núñez     614 555 0101
--   Honeywell N / Laura Soto 614 555 0102
--   Honeywell Sur / Diego Paz 614 555 0103
--   Safran / Mariana Quintero 614 555 0104
--   Textron / Héctor Valdez  614 555 0105
--   GCC / Patricia Rivas     614 555 0106

begin;

-- ---------------------------------------------------------------------------
-- Limpieza del seed anterior (idempotencia)
-- ---------------------------------------------------------------------------
delete from public.evidencias
where orden_id in (
  select o.id
  from public.ordenes o
  join public.plantas p on p.id = o.planta_id
  where o.folio like 'SEED-%'
     or p.nombre in (
       'Ford Complejo de Motores Chihuahua',
       'Honeywell Manufacturas de Chihuahua',
       'Honeywell Sur Aerospace',
       'Safran Cabin Chihuahua',
       'Textron Aviation',
       'GCC Planta Chihuahua'
     )
);

delete from public.ordenes
where folio like 'SEED-%'
   or planta_id in (
     select id from public.plantas
     where nombre in (
       'Ford Complejo de Motores Chihuahua',
       'Honeywell Manufacturas de Chihuahua',
       'Honeywell Sur Aerospace',
       'Safran Cabin Chihuahua',
       'Textron Aviation',
       'GCC Planta Chihuahua'
     )
   );

delete from public.plantas
where nombre in (
  'Ford Complejo de Motores Chihuahua',
  'Honeywell Manufacturas de Chihuahua',
  'Honeywell Sur Aerospace',
  'Safran Cabin Chihuahua',
  'Textron Aviation',
  'GCC Planta Chihuahua'
);

-- ---------------------------------------------------------------------------
-- A) 6 plantas — direcciones reales; contacto y correo FICTICIOS (@ejemplo.com)
-- ---------------------------------------------------------------------------
insert into public.plantas (
  nombre, cliente, correo_contacto, direccion, latitud, longitud, geocerca_metros
) values
(
  'Ford Complejo de Motores Chihuahua',
  'Roberto Núñez',
  'contacto.ford@ejemplo.com',
  'Km 11.5 Carretera Chihuahua–Cd. Juárez, C.P. 31109, Chihuahua, Chih., México',
  28.717079, -106.119804, 150
  -- Nominatim: Complejo industrial Chihuahua (OSM no indexa el pin exacto de Ford motores)
),
(
  'Honeywell Manufacturas de Chihuahua',
  'Laura Soto',
  'mantenimiento.honeywell.norte@ejemplo.com',
  'Av. Cristóbal Colón 11364, Complejo Industrial Chihuahua, C.P. 31136, Chihuahua, Chih., México',
  28.704848, -106.127459, 150
  -- Nominatim: Cristobal Colon + Complejo Industrial Chihuahua
),
(
  'Honeywell Sur Aerospace',
  'Diego Paz',
  'planta.honeywell.sur@ejemplo.com',
  'Vialidad Tabalaopa 8507, Parque Industrial Ávalos, C.P. 31074, Chihuahua, Chih., México',
  28.615737, -106.007663, 150
  -- Nominatim: Colonia Avalos (C.P. 31074). Parque Industrial Ávalos no aparece en OSM
),
(
  'Safran Cabin Chihuahua',
  'Mariana Quintero',
  'servicio.safran@ejemplo.com',
  'Av. Tabalaopa 8903, Ávalos, C.P. 31385, Chihuahua, Chih., México',
  28.650600, -105.970300, 150
  -- Coordenadas del requerimiento
),
(
  'Textron Aviation',
  'Héctor Valdez',
  'mantenimiento.textron@ejemplo.com',
  'Av. Miguel de Cervantes Saavedra 140, Complejo Industrial Chihuahua, C.P. 31136, Chihuahua, Chih., México',
  28.718500, -106.132000, 150
  -- Coordenadas del requerimiento (cerca de Av. Cervantes en OSM: 28.7178, -106.1338)
),
(
  'GCC Planta Chihuahua',
  'Patricia Rivas',
  'mantenimiento.gcc@ejemplo.com',
  'Av. Vicente Suárez y Calle 6a s/n, Zona Industrial Nombre de Dios, C.P. 31105, Chihuahua, Chih., México',
  28.685562, -106.090173, 150
  -- Nominatim: Cementos de Chihuahua (GCC). Vicente Suárez OSM: 28.6896, -106.0813
);

-- ---------------------------------------------------------------------------
-- B) 8 órdenes — folios SEED-01 … SEED-08
-- Técnicos (seed_perfiles.sql):
--   Miguel Torres  12e55ca4-3e98-46c5-99de-ea3d1d25fa76
--   Ana Ruiz       d79446e6-8ba6-4bf8-9341-5ffc55394902
-- ---------------------------------------------------------------------------
insert into public.ordenes (
  folio, planta_id, tecnico_id, descripcion, fecha_programada, estado,
  temp_max_c, temp_min_c, probabilidad_lluvia, pronostico_disponible,
  hora_llegada, lat_llegada, lng_llegada, hora_cierre, notas, motivo_cancelacion
)
values
-- ASIGNADA (2)
(
  'SEED-01',
  (select id from public.plantas where nombre = 'Ford Complejo de Motores Chihuahua'),
  '12e55ca4-3e98-46c5-99de-ea3d1d25fa76',
  'Fuga de refrigerante en compresor de aire acondicionado de línea de ensamble. Revisar sellos y recarga.',
  (current_date + 1),
  'ASIGNADA',
  29.0, 8.0, 20, true,
  null, null, null, null, null, null
),
(
  'SEED-02',
  (select id from public.plantas where nombre = 'Honeywell Manufacturas de Chihuahua'),
  'd79446e6-8ba6-4bf8-9341-5ffc55394902',
  'Mantenimiento preventivo de montacargas eléctricos: revisión de baterías, frenos y horquillas.',
  (current_date + 2),
  'ASIGNADA',
  28.0, 7.0, 10, true,
  null, null, null, null, null, null
),
-- EN_SITIO (2)
(
  'SEED-03',
  (select id from public.plantas where nombre = 'Honeywell Sur Aerospace'),
  '12e55ca4-3e98-46c5-99de-ea3d1d25fa76',
  'Tablero eléctrico con disparos intermitentes en celda de ensamble. Diagnóstico de protecciones.',
  current_date,
  'EN_SITIO',
  30.0, 9.0, 15, true,
  now() - interval '45 minutes', 28.615737, -106.007663, null, null, null
),
(
  'SEED-04',
  (select id from public.plantas where nombre = 'Safran Cabin Chihuahua'),
  'd79446e6-8ba6-4bf8-9341-5ffc55394902',
  'Vibración anormal en compresor de aire comprimido. Verificar anclajes y alineación.',
  current_date,
  'EN_SITIO',
  31.0, 10.0, 5, true,
  now() - interval '20 minutes', 28.650600, -105.970300, null, null, null
),
-- COMPLETADA (2)
(
  'SEED-05',
  (select id from public.plantas where nombre = 'Textron Aviation'),
  '12e55ca4-3e98-46c5-99de-ea3d1d25fa76',
  'Cambio de contactores y limpieza de tablero de control de horno de pintura.',
  (current_date - 1),
  'COMPLETADA',
  27.0, 6.0, 40, true,
  now() - interval '5 hours', 28.718500, -106.132000,
  now() - interval '3 hours',
  'Se reemplazaron 2 contactores, se ajustó secuencia y se probaron ciclos en vacío. Sin alarmas.',
  null
),
(
  'SEED-06',
  (select id from public.plantas where nombre = 'GCC Planta Chihuahua'),
  'd79446e6-8ba6-4bf8-9341-5ffc55394902',
  'Fuga de aceite en unidad hidráulica de banda transportadora. Sellado y prueba de presión.',
  (current_date - 2),
  'COMPLETADA',
  26.0, 5.0, 30, true,
  now() - interval '30 hours', 28.685562, -106.090173,
  now() - interval '28 hours',
  'Se sustituyó reten y manguera dañada. Prueba 30 min sin fugas. Cliente conforme.',
  null
),
-- CANCELADA (2) — solo desde ASIGNADA (HU-18)
(
  'SEED-07',
  (select id from public.plantas where nombre = 'Ford Complejo de Motores Chihuahua'),
  '12e55ca4-3e98-46c5-99de-ea3d1d25fa76',
  'Revisión de subestación por ruido en transformador (cancelada por paro de planta).',
  (current_date - 3),
  'CANCELADA',
  null, null, null, false,
  null, null, null, null, null,
  'Cliente solicitó cancelar: paro programado de producción movió la ventana de servicio.'
),
(
  'SEED-08',
  (select id from public.plantas where nombre = 'Honeywell Manufacturas de Chihuahua'),
  'd79446e6-8ba6-4bf8-9341-5ffc55394902',
  'Calibración de sensores de temperatura en cámara de prueba (cancelada).',
  (current_date + 3),
  'CANCELADA',
  32.0, 11.0, 0, true,
  null, null, null, null, null,
  'Refacciones no disponibles esta semana; se reagendará en nueva orden.'
);

-- ---------------------------------------------------------------------------
-- Verificación de rango geográfico
-- ---------------------------------------------------------------------------
do $$
declare
  fuera record;
  hallados int := 0;
begin
  for fuera in
    select nombre, latitud, longitud
    from public.plantas
    where nombre in (
      'Ford Complejo de Motores Chihuahua',
      'Honeywell Manufacturas de Chihuahua',
      'Honeywell Sur Aerospace',
      'Safran Cabin Chihuahua',
      'Textron Aviation',
      'GCC Planta Chihuahua'
    )
    and (
      latitud < 28.55 or latitud > 28.80
      or longitud < -106.20 or longitud > -105.95
    )
  loop
    hallados := hallados + 1;
    raise notice 'FUERA DE RANGO: % (%, %)', fuera.nombre, fuera.latitud, fuera.longitud;
  end loop;

  if hallados = 0 then
    raise notice 'OK: las 6 plantas seed están dentro del rango de Chihuahua capital.';
  end if;
end $$;

commit;

-- Resumen (aparece en Results del SQL Editor)
select 'plantas_seed' as tipo, count(*)::text as detalle
from public.plantas
where nombre in (
  'Ford Complejo de Motores Chihuahua',
  'Honeywell Manufacturas de Chihuahua',
  'Honeywell Sur Aerospace',
  'Safran Cabin Chihuahua',
  'Textron Aviation',
  'GCC Planta Chihuahua'
)
union all
select 'ordenes_seed', count(*)::text
from public.ordenes where folio like 'SEED-%'
union all
select 'estado', estado::text || ' = ' || count(*)::text
from public.ordenes
where folio like 'SEED-%'
group by estado
order by 1, 2;
