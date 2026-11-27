# CampoServ v1.0

Sistema de gestión de servicio técnico en campo para **Servicios Industriales del Norte (SINSA)**.

- **Panel web** (`/web`): coordinación de plantas y órdenes  
- **App Android** (`/mobile`): técnicos en campo  

> Este README se completará con arquitectura, variables de entorno, cómo correr en local e historias implementadas antes de la entrega.

## Estructura

```
empresa/
├── web/       # SvelteKit + Tailwind (panel web)
├── mobile/    # Flutter (app Android)
└── README.md
```

## Cómo correr en local (borrador)

### Panel web

```bash
cd web
npm install
npm run dev
```

### App Android

```bash
cd mobile
flutter pub get
flutter run
```

## Stack

- Web: SvelteKit + Tailwind CSS  
- Backend/datos: Supabase (pendiente de conectar)  
- Móvil: Flutter (Android)  
- Correo: Resend  
