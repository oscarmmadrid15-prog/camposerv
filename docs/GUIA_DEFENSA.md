# Guía para defender el código

Cada punto: qué hace, dónde está, y cómo explicarlo.

1. **Autorización con RLS** (`supabase/migrations/0001_esquema.sql`, sección Row Level Security). Las reglas viven en la base de datos: aunque alguien llame a la API con su propio token, solo ve lo que su rol permite.
2. **Máquina de estados** (`ordenes_guard`). Un trigger BEFORE UPDATE valida transiciones y exige fotos y notas para completar. Es la única fuente de verdad: web y app no pueden saltársela.
3. **Geocerca en el servidor** (`registrar_llegada` + `distancia_m`, fórmula de Haversine). La app solo muestra la distancia; la validación real ocurre en la función.
4. **Por qué el técnico no tiene UPDATE directo.** Para que no pueda cambiar estados ni coordenadas; solo puede llamar a dos funciones controladas (SECURITY DEFINER con `search_path` fijo).
5. **Fotos privadas** (bucket `evidencias`, políticas en `storage.objects`). Rutas `{orden_id}/archivo.jpg`; solo el técnico dueño con orden EN_SITIO sube; se ven con URL firmada.
6. **Tiempo real** (`web/src/routes/ordenes/+page.svelte`). Suscripción `postgres_changes` a `ordenes`; cualquier cambio vuelve a cargar el tablero.
7. **Correo del reporte** (`web/src/routes/api/enviar-reporte/+server.js`). Corre en el servidor para proteger la llave de Resend. Usa el token del coordinador, verifica su rol con `mi_rol()`, arma el correo con URLs firmadas y guarda éxito o error en la orden para permitir reintento.
8. **Nominatim por el servidor** (`api/geocodificar`). Cumple la política de uso: User-Agent propio y máximo 1 petición por segundo.
9. **Clima tolerante a fallas** (`web/src/lib/clima.js`). Tiempo límite de 5 s; si falla, la orden se crea con "pronóstico no disponible".
10. **App Flutter** (`mobile/lib/screens/orden_detalle_screen.dart`). Flujo del técnico: GPS en vivo, botón habilitado a ≤ 150 m, fotos comprimidas, cierre.

Preguntas probables: ¿por qué Supabase en vez de Express? ¿qué pasa si el técnico manipula la app? (la base lo rechaza) ¿dónde están los secretos? (variables de Vercel y secretos de GitHub, nunca en el repo).
