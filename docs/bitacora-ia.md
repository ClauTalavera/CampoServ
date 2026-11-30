# Bitácora de desarrollo con IA — CampoServ

**Proyecto:** CampoServ v1.0  
**Inicio formal de esta bitácora:** 29 de noviembre de 2026  
**Herramienta:** Cursor (agente de IA en el IDE)  
**Entrega:** se completa y entrega al final del proyecto (entregable 8 del profesor)

> Este documento registra **a partir de esta fecha** los prompts, decisiones clave, errores difíciles y cómo se resolvieron.  
> La IA actualizará este archivo en cada paso significativo. Al cerrar el MVP se entrega la versión final.

---

## 1. Herramientas de IA

| Herramienta | Para qué se usa |
|-------------|-----------------|
| Cursor Agent (chat) | Planear, escribir código, SQL, guiar pasos y documentar esta bitácora |

---

## 2. Contexto previo (sin detalle de prompts)

Antes del 29-nov ya existía avance técnico: monorepo GitHub (`web` + `mobile`), esquema Supabase, usuarios de prueba y pantalla de login con marca SINSA.  
**Esta bitácora formal no reconstruye esos prompts**; documenta el trabajo **desde ahora** hasta la entrega.

---

## 3. Registro (desde 29-nov-2026)

### 2026-11-29 — Inicio formal de la bitácora

**Prompt:**  
> el archivo de prompts y uso de ia necesito que lo crees a partir de Ahora y puedas entregarmelo al final del proyecto

**Qué hizo la IA:**  
Creó / reinició este archivo `docs/bitacora-ia.md` como bitácora oficial desde hoy. Acordó actualizarlo en cada paso y entregarlo al final.

**Decisión clave:**  
La bitácora entregable empieza el 29-nov-2026. Se irá llenando paso a paso; la versión final se entrega con el resto del proyecto.

**Error / resolución:** N/A

---

### 2026-11-29 — Recrear 3 usuarios de prueba desde cero

**Prompt:**  
> Borre todos los usuarios, necesito que me auxilies en la creación de los tres usuarios desde cero, con contraseñas, no batallar para entrar.

**Qué hizo la IA:**  
Preparó SQL de limpieza de `perfiles`, credenciales fijas documentadas y guía clic a clic en Supabase Auth (Auto Confirm + mismo password). Pedirá los 3 UUID para insertar roles.

**Decisión clave:**  
Usar correos `@sinsa.test` fijos y una misma contraseña fuerte acordada fuera del repositorio; Confirm email desactivado; Auto Confirm al crear. Verificar login por API antes del panel web.

**Error / resolución:**  
Antes fallaba `invalid_credentials` por desfase correo/contraseña/UUID. Se evita recreando usuarios con datos fijos y comprobando Auth.

---

### 2026-11-29 — UUID de los 3 usuarios nuevos y seed de perfiles

**Prompt:**  
> (usuario envió tres UUID uno por uno tras recrear cuentas en Auth)

**Qué hizo la IA:**  
Generó `seed_perfiles.sql` y verificó login por API. Los UUID no coincidían con el orden de envío: se reasignaron según el correo real en Auth.

**Decisión clave:**  
Roles solo en `perfiles`; credenciales fuera del repo. Login web solo para `COORDINADOR`.

**Error / resolución:**  
Orden de UUID ≠ correo. Se corrigió mapeando cada UUID al email que sí autentica en Auth (`coordinador` → `01a61994-...`).

---

### 2026-11-29 — Error “cuenta no tiene perfil” al login

**Prompt:**  
> me dice que la cuenta no tiene perfil. Avisa al equipo de desarrollo

**Qué hizo la IA:**  
Ajustó el login para llamar `setSession` tras `signInWithPassword` (así RLS ve al usuario) y mejoró el mensaje de error con el `user id`. Pidió re-ejecutar `seed_perfiles.sql`.

**Decisión clave:**  
Tras autenticar, fijar la sesión en el cliente servidor antes de consultar `perfiles`; si no, la fila existe pero RLS la oculta y parece “sin perfil”.

**Error / resolución:**  
Síntoma: Auth OK + mensaje sin perfil. Causa probable: consulta sin JWT o SQL de perfiles no ejecutado. Mitigación: `setSession` + re-seed.

---

### 2026-11-29 — permission denied for table perfiles

**Prompt:**  
> Error al leer perfil: permission denied for table perfile

**Qué hizo la IA:**  
Creó `supabase/grants.sql` y añadió los `GRANT` al `schema.sql` para `authenticated` sobre perfiles/plantas/ordenes/evidencias.

**Decisión clave:**  
RLS no basta: Postgres exige `GRANT` de tabla al rol `authenticated`. Sin eso el login autentica pero no puede leer el perfil.

**Error / resolución:**  
`permission denied for table perfiles` → ejecutar grants explícitos.

---

### 2026-11-29 — Reintento: permission denied al leer perfil

**Prompt:**  
> me vuelve a salir lo mismo , resuelvelo por favor

**Qué hizo la IA:**  
Login con cliente Supabase usando `Authorization: Bearer` del access_token; añadió RPC `get_mi_perfil()` (security definer) y `grants.sql` más completo (incl. anon/authenticated).

**Decisión clave:**  
No confiar solo en cookies mid-request; leer perfil con JWT explícito + función `security definer`.

**Error / resolución:**  
Persistía `permission denied` → consulta iba como `anon` sin grants útiles / sin JWT. Mitigado con Bearer + RPC + GRANT ALL.

---

### 2026-11-29 — invalid_credentials otra vez (falso positivo de tipeo)

**Prompt:**  
> No se pudo iniciar sesión (invalid_credentials): Invalid login credentials

**Qué hizo la IA:**  
Verificó por API y por POST al panel que la cuenta coordinadora de prueba sí autentica y redirige a `/tablero`. Añadió ayuda de correo de prueba en el login (sin publicar la contraseña en el repo).

**Decisión clave:**  
El fallo era de captura manual (correo/contraseña), no de Auth. Facilitar demo credentials en UI de desarrollo.

**Error / resolución:**  
Credenciales válidas en servidor; usuario veía invalid_credentials al escribir distinto. Mitigación: autofill en login.

---

### 2026-11-29 — Paso 4.1 OK → inicio Paso 4.2 Plantas

**Prompt:**  
> paso 4.1 ok

**Qué hizo la IA:**  
Implementó listado/alta/edición de plantas, botón Ubicar (Nominatim E1), mapa Leaflet + OSM (E3) con círculo de geocerca 150 m, navegación SINSA entre Tablero y Plantas.

**Decisión clave:**  
Geocodificar solo al ubicar/guardar (no en cada listado); User-Agent identificable; fallback a lat/lng manual si Nominatim falla.

**Error / resolución:** N/A (pendiente prueba de usuaria)

---

### 2026-11-29 — Fix `$lib` → `#lib` (SvelteKit 3)

**Prompt:**  
> El login ya funciona, pero al entrar a /tablero sale module_removed_lib: $lib has been removed. Use #lib instead… Corrígelo en todo el proyecto web…

**Qué hizo la IA:**  
Reemplazó imports `$lib` por `#lib` en todo `web/src`. Un script fallido vació archivos; se restauraron. Reinició `npm run dev` y verificó `/tablero`.

**Decisión clave:**  
En este scaffold de SvelteKit 3 el alias correcto es `#lib` (package.json imports), no reactivar `$lib`.

**Error / resolución:**  
`module_removed_lib` → migrar a `#lib`; recuperación de archivos vaciados por un replace fallido en PowerShell. Luego `/tablero` fallaba por `$app/stores` removido → `AppHeader` migrado a `$app/state`. Verificado: `/tablero` 200 sin errores.

---

### 2026-11-29 — Paso 4.3 Crear orden + Open-Meteo

**Prompt:**  
> 4.2 ok

**Qué hizo la IA:**  
Pantalla `/ordenes/nueva` (planta, técnico, fecha, descripción), consulta Open-Meteo al guardar, guarda temp máx/mín y lluvia; si falla deja “Pronóstico no disponible” y crea la orden igual. Folio automático por trigger SQL.

**Decisión clave:**  
El clima no bloquea la creación (HU-05 / RNF-08). Alerta extrema se calculará/mostrará en detalle del tablero (4.4); al crear ya se persisten los campos de pronóstico.

**Error / resolución:** N/A (pendiente prueba)

---

### 2026-11-29 — 500 al guardar planta (`parent is not a function`)

**Prompt:**  
> al querer guardar plantel me sale 500 internal error

**Qué hizo la IA:**  
En actions de formularios reemplazó `parent()` por `locals.safeGetSession()` (plantas nueva/editar y crear orden).

**Decisión clave:**  
`parent()` solo existe en `load`, no en form actions de SvelteKit.

**Error / resolución:**  
`TypeError: parent is not a function` en `?/guardar` → usar `safeGetSession`.

---

### 2026-11-29 — Mejorar Ubicar/mapa de plantas (Chihuahua)

**Prompt:**  
> La planta se guarda bien, pero la búsqueda de dirección falla… limitar a MX + viewbox Chihuahua, lista de resultados, mapa centrado, clic/arrastre del marcador con geocerca, mensaje en español si no encuentra.

**Qué hizo la IA:**  
Nominatim con `countrycodes=mx` + viewbox Chihuahua + sufijo de ciudad; hasta 5 candidatos elegibles; mapa siempre visible centrado en Chihuahua; marcador arrastrable y clic actualizan lat/lng guardados.

**Decisión clave:**  
No auto-elegir el primer resultado; la fuente de verdad al guardar son las coordenadas del marcador/formulario.

**Error / resolución:**  
Nominatim devolvía Juárez u omitía colonias → sesgo geográfico + selección manual + fallback en mapa.

---

### 2026-11-29 — Editar planta no persistía coordenadas nuevas

**Prompt:**  
> Al editar una planta… cambio dirección/mapa, guardo, y vuelve la ubicación anterior… que lat/lng del marcador se envíen al update…

**Qué hizo la IA:**  
Quitó el `$effect` que repponía lat/lng viejos desde el `form` de Ubicar; Ubicar ya no devuelve coordenadas; el borrador solo se resincroniza si cambia `id` o `updated_at` de la planta; tras guardar redirige a la misma ficha con `?guardado=1`. Verificado update real a `28.652222,-106.102222`.

**Decisión clave:**  
La fuente de verdad al editar es el marcador/inputs del cliente hasta guardar; el servidor no debe devolver coords viejas en la acción Ubicar.

**Error / resolución:**  
Coords nuevas se perdían al volver del action Ubicar / al recargar estado. Mitigado + prueba de update confirmada.

---

### 2026-11-29 — Ubicar otra vez “no encontró dirección”

**Prompt:**  
> me dice de nuevo que no se encontró la dirección

**Qué hizo la IA:**  
Corrigió el formulario de nueva planta: la dirección usaba `value=` controlado y se borraba al mover el mapa. Pasó a `bind:value`. Nominatim ahora reintenta con/sin viewbox y varias variantes de consulta, ordenando por cercanía a Chihuahua.

**Decisión clave:**  
Todos los campos del formulario de planta van con `bind:value` para que no se pierdan al interactuar con el mapa.

**Error / resolución:**  
Dirección se vaciaba en re-render → Nominatim buscaba vacío / fallaba. + búsquedas de respaldo.

---

### 2026-11-29 — Dirección Requena / Haciendas del Real no encontrada

**Prompt:**  
> No encontramos la dirección… (buscamos: “Chihuahua, chihuahua, requena 13411, Haciendas del Real”)

**Qué hizo la IA:**  
Búsqueda por partes: quita número de casa, prueba calle+ciudad y colonia+ciudad, filtra Ciudad Juárez, prioriza Chihuahua capital. Verificado: ahora devuelve “Calle Requena, Hacienda Carlota…”.

**Decisión clave:**  
OSM no tiene el número 13411; se ofrece la calle/colonia más cercana y el usuario ajusta el marcador.

**Error / resolución:**  
Query completa = 0 resultados → fallback a `Calle Requena, Chihuahua`.

---

### 2026-11-29 — Elegir resultado no movía el mapa

**Prompt:**  
> Escribo dirección, elijo resultado, pulso Ubicar y el mapa no se mueve… revisar geocodificación, setView, lat/lng, console.log…

**Qué hizo la IA:**  
Unificó formulario+mapa en `PlantaFormMapa.svelte` con `enhance` (no pierde coords al buscar). Al elegir resultado actualiza lat/lng numéricos, `focusSeq` y `flyTo` en `MapaPlanta.svelte`. Renombró botón a “Buscar dirección”. `console.log` temporal de coordenadas.

**Decisión clave:**  
Elegir resultado = aplicar ubicación. “Buscar” solo lista candidatos; no debe resetear el marcador.

**Error / resolución:**  
Tras Ubicar se recargaba el form y volvían coords viejas; el mapa no se forzaba a recentrar. Mitigado con enhance + focusSeq/flyTo.

---

### 2026-11-29 — Usuario confirma mapa/dirección OK (“listo”)

**Prompt:**  
> listo

**Qué hizo la IA:**  
Dio por cerrado el arreglo de Ubicar/mapa. Pidió probar Paso 4.3 (crear orden con clima).

**Decisión clave:**  
Priorizar flujo obligatorio del profesor: orden con Open-Meteo → luego tablero.

**Error / resolución:** N/A

---

### 2026-11-29 — HU-02 APK firmado de release

**Prompt:**  
> Generar APK release firmado, keystore fuera de Git, commit/push, guía Release GitHub v1.0.0.

**Qué hizo la IA:**  
Confirmó Supabase producción en `config.dart` (sin password en código). Creó keystore JKS + `key.properties` (gitignored), firmó APK v1.0.0, copió a `mobile/releases/CampoServ-v1.0.0.apk`.

**Decisión clave:**  
Firma v2 con keystore local; el APK no se sube al repo (solo al Release de GitHub).

**Error / resolución:** N/A

---

### 2026-11-29 — HU-02 APK firmado de release

**Prompt:**  
> Generar APK release firmado, keystore fuera de Git, commit/push, guía Release GitHub v1.0.0.

**Qué hizo la IA:**  
Confirmó Supabase producción en `config.dart` (sin password en código). Creó keystore JKS + `key.properties` (gitignored), firmó APK v1.0.0, copió a `mobile/releases/CampoServ-v1.0.0.apk`.

**Decisión clave:**  
Firma v2 con keystore local; el APK no se sube al repo (solo al Release de GitHub).

**Error / resolución:** N/A

---

### 2026-11-29 — Fix evidencias Storage + compresión (RNF-08/09)

**Prompt:**  
> Foto Antes queda pendiente; revisar bucket/políticas, errores claros, compresión, logs; script SQL si falta.

**Qué hizo la IA:**  
Creó `storage_evidencias.sql` (bucket + SELECT/INSERT/UPDATE + UPDATE tabla). Mejoró subida Flutter con `flutter_image_compress`, mensajes/reintento y logs `[CampoServ]`.

**Decisión clave:**  
Políticas por carpeta `{orden_id}/…` y orden EN_SITIO del técnico; UPDATE en Storage obligatorio por `upsert`.

**Error / resolución:**  
Sin política UPDATE, `uploadBinary(upsert:true)` falla y la UI no marcaba OK.

---

### 2026-11-29 — App Flutter del técnico (HU-07/08/09 base)

**Prompt:**  
> Paso 2 OK. Emulador en pantalla de inicio. Sigamos con la app del técnico.

**Qué hizo la IA:**  
Implementó login técnico, lista de órdenes abiertas (ASIGNADA/EN_SITIO) con pull-to-refresh, detalle con clima, check-in por geocerca 150 m, fotos Antes/Después (cámara/galería) y cierre con notas. Conectó Supabase con anon key pública.

**Decisión clave:**  
Solo rol TECNICO en la app; coordinador queda en el panel web.

**Error / resolución:** N/A

---

### 2026-11-29 — HU-10 reporte por correo (Brevo)

**Prompt:**  
> Implementar HU-10: botón enviar reporte en COMPLETADA, desde servidor, llave fuera de Git, Brevo/Resend gratis sin tarjeta.

**Qué hizo la IA:**  
Eligió Brevo (free sin tarjeta). Action `enviar_reporte` en detalle, HTML con folio/planta/técnico/horas/notas/enlaces de fotos, guarda `reporte_enviado_at`. Vars privadas `BREVO_*` en `env.ts` + `.env.example`.

**Decisión clave:**  
Solo servidor (`$app/env/private`); reintento permitido si falla o para reenviar.

**Error / resolución:** N/A

---

### 2026-11-29 — HU-11 Realtime en tablero (sin polling)

**Prompt:**  
> Revisar HU-11: tablero actualiza en ≤5 s con Supabase Realtime, no recargas periódicas. Qué activar en Supabase.

**Qué hizo la IA:**  
Reforzó `/tablero` con canal WebSocket `postgres_changes`, badge “En vivo”, refresco cliente al evento (sin setInterval). Añadió `enable_realtime_ordenes.sql` y pasos de Dashboard (tabla `ordenes` → Realtime ON).

**Decisión clave:**  
No usar polling; al evento Realtime se vuelve a consultar la lista con el cliente browser.

**Error / resolución:** N/A

---

### 2026-11-29 — Fix migrate_estados_pdf (DROP POLICY antes de ALTER TYPE)

**Prompt:**  
> ERROR 0A000: cannot alter type of a column used in a policy… Corrige el script: DROP políticas que usan estado, migrar enum, recrear políticas.

**Qué hizo la IA:**  
Reescribió `migrate_estados_pdf.sql`: drop `ordenes_update` + `evidencias_insert_tecnico` (+ índice), migra enum, recrea políticas e índice.

**Decisión clave:**  
Solo esas dos políticas referencian `ordenes.estado` en el schema; no hay vistas/funciones/triggers que la usen.

**Error / resolución:**  
Postgres bloquea ALTER TYPE si una policy depende de la columna → dropear policies primero.

---

### 2026-11-29 — Ajuste estados al PDF §7 (quitar PENDIENTE/EN_CAMINO)

**Prompt:**  
> Revisión §7: solo ASIGNADA → EN_SITIO → COMPLETADA; CANCELADA desde ASIGNADA. Quitar PENDIENTE/EN_CAMINO, seed 2×4, HU-18, colores, scripts SQL.

**Qué hizo la IA:**  
Creó `migrate_estados_pdf.sql` (recrea enum), actualizó schema/RLS/types/badge/detalle/seed. Cancelar solo en ASIGNADA. Colores: azul/naranja/verde/gris.

**Decisión clave:**  
Cumplir PDF al pie; no mantener estados extra.

**Error / resolución:**  
Postgres no borra valores de enum → migración recrea el tipo.

---

### 2026-11-29 — Paso 4.4 Tablero y detalle (HU-06)

**Prompt:**  
> ya corrí la migración y el seed… Sigamos con el paso 4.4

**Qué hizo la IA:**  
Tablero con tabla (folio, planta, técnico, fecha, estado con color), filtros por estado, suscripción realtime básica, y detalle `/ordenes/[id]` (clima, check-in, notas, evidencias, cancelar en Pendiente/Asignada). Botón de reporte dejado para el paso de Resend.

**Decisión clave:**  
Colores PDF: ASIGNADA azul, EN_SITIO naranja, COMPLETADA verde; el resto con paleta coherente.

**Error / resolución:** N/A

---

### 2026-11-29 — Estados PENDIENTE y EN_CAMINO + seed a 6 estados

**Prompt:**  
> Agrega los estados PENDIENTE y EN CAMINO al sistema y reparte las 8 órdenes seed entre los 6 estados. Revisa los requisitos del profesor qué estados pide

**Qué hizo la IA:**  
Revisó el PDF: el profesor exige solo `ASIGNADA → EN_SITIO → COMPLETADA` (+ `CANCELADA` opcional HU-18). Aun así se agregaron `PENDIENTE` y `EN_CAMINO` como extensión. Creó `migrate_estados.sql`, actualizó `schema.sql`, `types.ts`, RLS y `seed_demo.sql` (8 órdenes / 6 estados).

**Decisión clave:**  
Nuevas órdenes siguen naciendo en `ASIGNADA` (cumplimiento del PDF). Ciclo ampliado documentado: PENDIENTE → ASIGNADA → EN_CAMINO → EN_SITIO → COMPLETADA.

**Error / resolución:** N/A

---

### 2026-11-29 — Seed de entrega (6 plantas + 8 órdenes)

**Prompt:**  
> Datos de prueba idempotentes: 6 plantas reales de Chihuahua capital (direcciones exactas, contactos/correos ficticios @ejemplo.com), 8 órdenes en estados distintos, geocodificar como Ubicar, rango ciudad, instrucciones PowerShell.

**Qué hizo la IA:**  
Creó `supabase/seed_demo.sql` (borra SEED-* / plantas por nombre y reinserta). Geocodificó con Nominatim (mismo servicio que Ubicar). Estados del sistema: solo 4 → 2 órdenes por estado. Coordenadas dentro de lat 28.55–28.80 / lng -106.20–-105.95.

**Decisión clave:**  
Correos solo `@ejemplo.com`. Contacto en columna `cliente` (no hay `telefono` en el esquema; teléfonos ficticios documentados en comentarios SQL).

**Error / resolución:**  
OSM no tiene pin exacto de Ford/Honeywell/Parque Ávalos; se usó Complejo Industrial / Colonia Avalos / Cementos de Chihuahua (GCC) + coords del requerimiento para Safran y Textron.

---

<!-- Las siguientes entradas las agrega la IA en cada paso -->

---

## 4. Resumen final (se completa al cerrar el proyecto)

- Historias implementadas: _(pendiente)_
- Errores más difíciles: _(pendiente)_
- Lecciones para la defensa: _(pendiente)_
