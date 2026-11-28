# Bitácora de desarrollo con IA

Herramienta: Claude (Anthropic), usado como asistente de programación para todo el proyecto.

| Etapa | Qué se pidió | Qué produjo la IA | Qué revisé / decidí yo |
|---|---|---|---|
| Análisis | Leer el PDF de requisitos y proponer plan | Resumen de historias, riesgos y plan por fines de semana | Aprobé el plan y el alcance |
| Stack | Elegir tecnología | Propuesta Supabase + SvelteKit + Flutter con justificación | Acepté el cambio respecto a Express/Mongo |
| Base de datos | Esquema, RLS, estados, geocerca | Migraciones, funciones `registrar_llegada` y `cerrar_orden`, trigger de estados | Revisé reglas de seguridad y pruebas con roles simulados |
| Panel web | Páginas, mapa, tiempo real, correo | Código SvelteKit y rutas del servidor | Probé el flujo completo con datos reales |
| App móvil | Pantallas, GPS, cámara | Código Flutter y flujo de CI para APK | Probé en mi teléfono Android |
| Documentación | README, guía de defensa, guion | Borradores | Los leí y ajusté |

## Casos donde corregí o rechacé a la IA

_Completar con casos reales durante las pruebas (errores encontrados, sugerencias descartadas y por qué)._
