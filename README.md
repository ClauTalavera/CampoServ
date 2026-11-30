# CampoServ v1.0

Sistema de gestión de **servicio técnico en campo** para **Servicios Industriales del Norte (SINSA)**, Chihuahua.

Permite a la coordinación registrar plantas industriales, crear órdenes de servicio con pronóstico del clima y seguirlas en un tablero en tiempo real; y a los técnicos, en una app Android, ver sus órdenes, registrar llegada por geocerca (150 m), subir fotos de evidencia y cerrar el servicio. Al completar una orden, el panel web puede enviar el reporte al correo del contacto de la planta.

**Monorepo:** `/web` (panel) · `/mobile` (app Android)

### Enlaces de producción

| Entregable | URL |
|------------|-----|
| Panel web | https://campo-serv.vercel.app/login |
| APK (GitHub Releases) | https://github.com/ClauTalavera/CampoServ/releases/tag/v1.0.0 |
| Repositorio | https://github.com/ClauTalavera/CampoServ |

---

## Arquitectura de componentes

```mermaid
flowchart TB
  subgraph clientes [Clientes]
    Web[Panel web SvelteKit]
    App[App Android Flutter]
  end

  subgraph hosting [Hosting gratuito]
    Vercel[Vercel CI/CD desde main]
    GH[GitHub Releases APK]
  end

  subgraph supabase [Supabase]
    Auth[Auth]
    DB[(PostgreSQL + RLS)]
    Storage[Storage evidencias]
    RT[Realtime ordenes]
  end

  subgraph apis [APIs externas]
    Nom[Nominatim OSM]
    Meteo[Open-Meteo]
    Tiles[Mosaicos OSM / Leaflet]
    Mail[Brevo correo transaccional]
  end

  Web --> Vercel
  App --> GH
  Web --> Auth
  App --> Auth
  Web --> DB
  App --> DB
  Web --> Storage
  App --> Storage
  Web --> RT
  Web --> Nom
  Web --> Meteo
  Web --> Tiles
  Web -->|ruta servidor| Mail
```

- **Web y app** comparten Auth, base de datos y Storage.
- La **seguridad** se aplica con RLS en PostgreSQL (un técnico solo ve/edita sus órdenes).
- El **correo** sale solo desde rutas de servidor de SvelteKit (nunca desde el navegador ni la app).
- **Realtime** actualiza el tablero cuando cambia el estado de una orden.

---

## Stack usado

| Capa | Tecnología |
|------|------------|
| Web | SvelteKit 3 + Tailwind CSS 4 + Leaflet |
| Backend / datos | Supabase (PostgreSQL, Auth, Storage, Realtime) + rutas de servidor SvelteKit |
| Móvil | Flutter (Android) |
| Mapas web | Leaflet + mosaicos OpenStreetMap |
| Correo | Brevo (API transaccional) |
| Despliegue web | Vercel (deploy automático desde `main`) |
| Distribución app | APK firmado en GitHub Releases |

### APIs externas (obligatorias)

| ID | Servicio | Uso |
|----|----------|-----|
| E1 | Nominatim (OSM) | Geocodificar dirección de planta |
| E2 | Open-Meteo | Pronóstico al crear la orden |
| E3 | Mosaicos OSM | Mapa y geocerca en el panel |
| E4 | Nager.Date | Aviso de feriado en México al elegir fecha (HU-17) |

### Justificación respecto al stack de referencia (§4.3)

El stack de referencia del documento es: SvelteKit + Tailwind, Supabase, Flutter, Leaflet/`flutter_map`, Resend o Brevo.

| Decisión | Motivo |
|----------|--------|
| **Brevo** (en lugar de Resend) | Capa gratuita **sin tarjeta de crédito**, alineada a la restricción de costo cero. |
| **Rutas de servidor SvelteKit** (no Edge Functions) | Suficientes para login, Nominatim, Open-Meteo y envío de correo; menos piezas que mantener en el MVP. |
| **Leaflet solo en web** | El mapa en la app es **HU-12 opcional**; el MVP usa mapa + geocerca en el panel. |
| **`@sveltejs/adapter-vercel`** | Despliegue CI/CD gratuito desde `main`, como pide HU-01. |

El resto coincide con la referencia: SvelteKit, Tailwind, Supabase, Flutter y OSM.

---

## Variables de entorno

**No subas archivos `.env` ni llaves al repositorio.** Copia `web/.env.example` a `web/.env` en local y configura las mismas claves en Vercel (Project → Settings → Environment Variables).

| Variable | Dónde | Descripción |
|----------|--------|-------------|
| `SUPABASE_URL` | Web (pública) | URL del proyecto Supabase |
| `SUPABASE_ANON_KEY` | Web (pública) | Llave anon / publishable del cliente |
| `BREVO_API_KEY` | Web (**privada**, solo servidor) | API key de Brevo |
| `BREVO_FROM_EMAIL` | Web (**privada**) | Remitente verificado en Brevo |
| `BREVO_FROM_NAME` | Web (**privada**, opcional) | Nombre del remitente |

La app Flutter usa la URL y la llave **pública** de Supabase en configuración de cliente (sin secretos de servicio). El keystore de firma Android y `key.properties` **no** van en Git.

Scripts SQL del esquema, seeds y Storage: carpeta `/supabase`.

---

## Cómo correr en local

### Requisitos

- Node.js 20+ y npm  
- Flutter estable + Android SDK / emulador (o dispositivo)  
- Proyecto Supabase con el esquema de `/supabase` aplicado  

### Panel web

```powershell
cd web
copy .env.example .env
# Edita .env con tus valores (sin subir el archivo)
npm install
npm run dev
```

Abre http://localhost:5173/

### App Android

```powershell
cd mobile
flutter pub get
flutter run
```

Para APK de release (firma local; requiere `mobile/android/key.properties` y el `.jks`, no versionados):

```powershell
cd mobile
flutter build apk --release
```

El APK queda en `mobile/build/app/outputs/flutter-apk/app-release.apk`.

---

## Historias implementadas (HU-01 … HU-11 + opcionales)

| ID | Historia | Estado |
|----|----------|--------|
| HU-01 | Despliegue web automático (Vercel + `main`) | Implementada |
| HU-02 | APK instalable en GitHub Releases | Implementada |
| HU-03 | Inicio de sesión y roles (Coordinador / Técnico) | Implementada |
| HU-04 | Plantas con geocodificación y geocerca 150 m | Implementada |
| HU-05 | Crear orden con pronóstico Open-Meteo (+ alerta extrema) | Implementada |
| HU-06 | Tablero de órdenes y detalle | Implementada |
| HU-07 | Mis órdenes en la app | Implementada |
| HU-08 | Check-in por geocerca | Implementada |
| HU-09 | Fotos de evidencia y cierre | Implementada |
| HU-10 | Enviar reporte por correo (Brevo, servidor) | Implementada |
| HU-11 | Tablero en tiempo real (Supabase Realtime) | Implementada |
| HU-17 | Aviso de día feriado (Nager.Date, México) | Implementada (opcional) |
| HU-18 | Cancelar orden ASIGNADA con motivo (panel web) | Implementada (opcional) |

Las credenciales de prueba y la bitácora de IA se entregan **por separado** (no en este README).

---

## Estructura del repositorio

```
CampoServ/
├── web/          # Panel SvelteKit
├── mobile/       # App Flutter Android
├── supabase/     # schema, grants, seeds, storage, realtime
├── docs/         # Bitácora de desarrollo con IA (sin secretos)
└── README.md
```
