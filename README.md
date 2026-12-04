# CampoServ

Sistema de gestión de servicio técnico en campo. El **coordinador** crea y da seguimiento a órdenes de servicio desde un panel web; el **técnico** las atiende desde una app Android, registra su llegada por GPS (geocerca de 150 m), toma fotos antes/después y cierra la orden. El cliente recibe un reporte por correo.

- Panel web (producción): https://camposerv-tau.vercel.app
- APK firmado: https://github.com/oscarmmadrid15-prog/camposerv/releases/latest
- Video de demostración: _enlace — se llena al grabarlo_

## Arquitectura

```mermaid
flowchart LR
  C[Coordinador] --> W[Panel web SvelteKit en Vercel]
  T[Técnico] --> A[App Flutter Android]
  W -->|supabase-js + sesión del usuario| S[(Supabase: Auth, Postgres con RLS, Storage, Realtime)]
  A -->|supabase_flutter + sesión del usuario| S
  W -->|ruta del servidor| R[Resend: correo al cliente]
  W -->|ruta del servidor| N[Nominatim: geocodificación]
  W --> M[Open-Meteo: pronóstico]
  S -. Realtime .-> W
```

## Stack y justificación

| Componente | Tecnología | Por qué |
|---|---|---|
| Panel web | SvelteKit (SPA) + Tailwind v4 + Leaflet | Poco código, rápido, despliegue automático en Vercel |
| App móvil | Flutter (Android) | Una sola base de código; GPS y cámara con plugins estables |
| Backend | Supabase (Postgres, Auth, Storage, Realtime) | Auth, base de datos relacional, fotos privadas y tiempo real en un solo servicio gratuito |
| Correo | Resend | API simple, plan gratuito |
| Mapas / clima | OpenStreetMap + Nominatim, Open-Meteo | Sin costo ni tarjeta |

**Cambio de stack respecto a la clase.** En proyectos anteriores usé Express + MongoDB Atlas. Aquí cambié a Supabase porque el requisito de tablero en tiempo real, fotos privadas con URLs firmadas y autorización por rol se resuelven de forma nativa con Realtime, Storage y RLS, sin mantener un servidor propio, y todo cabe en el plan gratuito. La autorización vive en la base de datos (RLS), por lo que ni el panel ni la app pueden saltarse las reglas.

## Seguridad (resumen)

- Cada tabla tiene RLS. El coordinador ve todo; el técnico solo sus órdenes, su planta y sus fotos.
- El técnico **no puede hacer UPDATE directo** en órdenes: solo con las funciones `registrar_llegada` (valida la geocerca en el servidor) y `cerrar_orden`.
- Un trigger impone la máquina de estados ASIGNADA → EN_SITIO → COMPLETADA (y ASIGNADA → CANCELADA con motivo) y exige fotos antes/después y notas para completar. Una orden completada ya no se edita (salvo el registro del envío del reporte).
- Fotos en un bucket **privado**; se muestran con URLs firmadas temporales.
- No existe ninguna llave de servicio en el código. La ruta de correo usa el token del coordinador que la llama y verifica su rol; la llave de Resend solo vive como variable privada en Vercel.
- La app y el panel solo llevan la llave pública (`publishable`) de Supabase.

## Historias de usuario implementadas

Inicio de sesión por rol; CRUD de plantas con geocodificación (Nominatim), mapa y radio de geocerca; creación de órdenes con pronóstico (Open-Meteo, alerta por calor > 38 °C o helada); tablero en forma de tabla con estados de color y actualización en tiempo real (Supabase Realtime); detalle de orden con fotos; cancelación con motivo; envío de reporte por correo con estado y reintento; app del técnico con lista de órdenes abiertas (pull-to-refresh), clima y mapa con la geocerca y la posición del técnico (HU-12 opcional), registro de llegada habilitado a ≤ 150 m con distancia en vivo, fotos comprimidas antes/después, notas y cierre; mensajes claros ante falta de red o permisos.

## Variables de entorno (solo nombres)

Panel web (`web/.env.example`):

| Variable | Dónde | Pública |
|---|---|---|
| `PUBLIC_SUPABASE_URL` | Vercel + local | Sí |
| `PUBLIC_SUPABASE_ANON_KEY` | Vercel + local | Sí (llave publishable) |
| `RESEND_API_KEY` | Solo Vercel | **No** |
| `REPORT_FROM` | Solo Vercel | No |
| `NOMINATIM_CONTACT` | Solo Vercel | No |

La app móvil usa `--dart-define=SUPABASE_URL=...` / `SUPABASE_ANON_KEY=...` (opcionales; trae valores públicos por defecto).

## Cómo correrlo localmente

Requisitos: Node 20+, Flutter estable, Android SDK, JDK 17.

1. **Base de datos.** Crea un proyecto en supabase.com, abre el SQL Editor y ejecuta `supabase/migrations/0001_esquema.sql`. Crea 3 usuarios en *Authentication → Users* (1 coordinador, 2 técnicos), asigna el rol como indica `supabase/seed.sql` y ejecuta el resto del seed. Desactiva *Allow new users to sign up* en *Authentication → Sign In / Providers*.
2. **Panel web.**
   ```bash
   cd web
   cp .env.example .env   # llena las variables
   npm install
   npm run dev
   ```
3. **App móvil.**
   ```bash
   cd mobile
   ./tools/preparar.sh                     # genera android/ y aplica permisos y firma
   flutter run                             # con un teléfono Android conectado
   flutter build apk --release             # APK
   ```

## Despliegue

- **Panel:** Vercel importa este repositorio con *Root Directory* = `web`; cada push a `main` despliega solo. Las variables se configuran en el panel de Vercel.
- **APK:** GitHub Actions (`.github/workflows/apk.yml`) compila y firma el APK al crear una etiqueta `v*` y lo publica en Releases. Secretos requeridos del repositorio: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

## Usuarios de prueba

Las credenciales se entregan por separado (no se guardan en el repositorio).

## Limitaciones conocidas

- Resend sin dominio propio solo entrega correos a la cuenta registrada; para producción real se necesita verificar un dominio.
- Un proyecto gratuito de Supabase se pausa tras ~1 semana sin actividad.
- Las coordenadas de las plantas de ejemplo son aproximadas.
- Bitácora de IA, guía de defensa y guion del video en `docs/`.
