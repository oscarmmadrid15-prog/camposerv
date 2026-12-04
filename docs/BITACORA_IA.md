# Bitácora de desarrollo con IA

**Herramienta usada:** Claude (Anthropic), como asistente de programación durante todo el proyecto. Yo tomé las decisiones de producto y alcance, ejecuté las pruebas en el teléfono y en producción, y revisé el resultado.

## Herramientas y decisiones clave

| Etapa | Qué pedí | Qué hizo la IA | Qué decidí o verifiqué yo |
|---|---|---|---|
| Análisis | Leer el PDF de requisitos y proponer un plan | Resumió las historias de usuario, los riesgos y un plan por días | Aprobé el alcance y el orden de trabajo |
| Stack | Elegir tecnología | Propuso Supabase + SvelteKit + Flutter y justificó el cambio frente a Express/MongoDB: tiempo real, fotos privadas y roles resueltos con servicios nativos y gratis | Acepté el cambio de stack |
| Base de datos | Esquema, roles y reglas de seguridad | Escribió tablas, políticas RLS, un trigger para los estados y las funciones `registrar_llegada` y `cerrar_orden` (la geocerca se valida en el servidor) | Revisé que el técnico no pueda modificar órdenes directamente y probé con usuarios de cada rol |
| Panel web | Páginas, mapa, tiempo real y reporte por correo | Generó el código SvelteKit y la ruta del servidor que envía el correo con la llave de Resend en el servidor | Probé el flujo completo en producción |
| App móvil | Pantallas, GPS, cámara y cierre | Generó el código Flutter y el flujo de GitHub Actions que firma y publica el APK | Un familiar la probó en un teléfono Android físico y me envió capturas y video |

## Errores más difíciles y cómo se resolvieron

1. **El APK no compilaba en GitHub Actions por la llave de firma.** El primer intento falló con `base64: invalid input`: la llave codificada se había pegado mal en el secreto de GitHub (el portapapeles se había sobrescrito). Con la IA identificamos el paso exacto que fallaba en los registros de Actions, volví a copiar la llave verificando su tamaño y actualicé el secreto.
2. **El APK falló de nuevo en la compilación de release.** El registro mostró una excepción de Android Lint (`LintDriver`) en el servidor de CI. La IA lo diagnosticó como un problema conocido del chequeo de lint en compilaciones release, no del código de la app, y desactivó esa verificación en el script que prepara el proyecto Android. Publicamos una nueva versión (v1.0.1) y la compilación pasó.
3. **Ícono del marcador del mapa roto en producción.** Leaflet no encontraba las imágenes de su marcador al empaquetarse con Vite. La IA importó los archivos de imagen de forma explícita y se corrigió.
4. **La orden de prueba no aparecía en la app.** Yo había creado la orden asignada al técnico equivocado. La IA revisó la base de datos, encontró la causa y reasignó la orden. Aprendí a verificar el técnico antes de crear una orden.
5. **Planta de prueba con coordenadas inválidas.** La dirección no se pudo geocodificar y el formulario tenía coordenadas cerca de (0, 0), lo que habría impedido el check-in. Obtuve las coordenadas exactas desde Google Maps y las capturé a mano, que es la salida que el sistema ofrece cuando la geocodificación falla.

## Cosas que la IA no pudo hacer y que hice yo

- Crear y configurar las cuentas de GitHub, Vercel y Resend, y generar la llave de firma.
- Probar la app en un teléfono físico: la IA no podía ejecutar Flutter ni acceder a un dispositivo, así que el primer arranque real de la app lo validé yo.

## Qué aprendí

Que la IA acelera mucho la construcción, pero los errores más caros aparecieron al desplegar y probar con datos reales (llaves, permisos, ubicación, datos mal asignados), y ahí la revisión humana fue lo que importó.
