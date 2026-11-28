-- Datos de demostración. Ejecutar en el SQL Editor de Supabase DESPUÉS de crear los 3 usuarios en
-- Authentication y de asignar el rol de coordinador (ver README). Las coordenadas son aproximadas:
-- en el panel se pueden corregir con el botón "Ubicar" o haciendo clic en el mapa.

-- Rol de coordinador (cambia el correo por el que creaste):
-- update public.profiles set rol = 'coordinador', nombre = 'Coordinador' where email = 'coordinador@camposerv.test';
-- update public.profiles set nombre = 'Técnico Uno' where email = 'tecnico1@camposerv.test';
-- update public.profiles set nombre = 'Técnico Dos' where email = 'tecnico2@camposerv.test';

insert into public.plantas (nombre, cliente, correo_contacto, direccion, latitud, longitud, radio_m) values
 ('Complejo Industrial Chihuahua', 'Industrias del Norte', 'contacto.cic@example.com', 'Av. Complejo Industrial Chihuahua, Chihuahua, Chih.', 28.7160, -106.0720, 150),
 ('Parque Industrial Nombre de Dios', 'Manufacturas del Desierto', 'contacto.nd@example.com', 'Parque Industrial Nombre de Dios, Chihuahua, Chih.', 28.7420, -106.0850, 150),
 ('Parque Industrial Las Américas', 'Logística Américas', 'contacto.am@example.com', 'Parque Industrial Las Américas, Chihuahua, Chih.', 28.6600, -106.1500, 150),
 ('Planta Avalos', 'Componentes Avalos', 'contacto.av@example.com', 'Av. Tecnológico, Chihuahua, Chih.', 28.6470, -106.0880, 150),
 ('Parque Industrial Júpiter', 'Plásticos Júpiter', 'contacto.ju@example.com', 'Parque Industrial Júpiter, Chihuahua, Chih.', 28.6980, -106.1900, 150),
 ('Planta Aeropuerto', 'Aeroservicios del Norte', 'contacto.ae@example.com', 'Carretera a Aldama, Chihuahua, Chih.', 28.7030, -105.9650, 150);

-- 8 órdenes en distintos estados (técnicos buscados por correo).
with t1 as (select id from public.profiles where email = 'tecnico1@camposerv.test'),
     t2 as (select id from public.profiles where email = 'tecnico2@camposerv.test'),
     p as (select id, nombre from public.plantas)
insert into public.ordenes (planta_id, tecnico_id, descripcion, fecha_programada, estado, llegada_en, llegada_distancia_m, cierre_en, notas, motivo_cancelacion)
select (select id from p where nombre = x.planta), (case x.t when 1 then (select id from t1) else (select id from t2) end),
       x.descr, now() + x.desfase, x.estado, x.llegada, x.dist, x.cierre, x.notas, x.motivo
from (values
 ('Complejo Industrial Chihuahua', 1, 'Mantenimiento preventivo de compresor de aire', interval '1 day', 'ASIGNADA',   null::timestamptz, null::float, null::timestamptz, null, null),
 ('Parque Industrial Nombre de Dios', 2, 'Revisión de tablero eléctrico principal', interval '2 days', 'ASIGNADA',   null, null, null, null, null),
 ('Parque Industrial Las Américas', 1, 'Calibración de sensores de temperatura', interval '3 hours', 'ASIGNADA',   null, null, null, null, null),
 ('Planta Avalos', 2, 'Cambio de bandas en línea de ensamble 2', interval '-1 hour', 'EN_SITIO', now() - interval '50 minutes', 42, null, null, null),
 ('Parque Industrial Júpiter', 1, 'Reparación de sistema de enfriamiento', interval '-2 hours', 'EN_SITIO', now() - interval '90 minutes', 87, null, null, null),
 ('Planta Aeropuerto', 2, 'Instalación de luminarias LED en nave 1', interval '-3 days', 'COMPLETADA', now() - interval '3 days', 35, now() - interval '3 days' + interval '2 hours', 'Se instalaron 24 luminarias y se probó el circuito.', null),
 ('Complejo Industrial Chihuahua', 2, 'Inspección de extintores y señalización', interval '-5 days', 'COMPLETADA', now() - interval '5 days', 60, now() - interval '5 days' + interval '90 minutes', 'Todo conforme; se repuso un extintor vencido.', null),
 ('Planta Avalos', 1, 'Servicio a montacargas', interval '-2 days', 'CANCELADA', null, null, null, null, 'El cliente reprogramó por paro de planta')
) as x(planta, t, descr, desfase, estado, llegada, dist, cierre, notas, motivo);
