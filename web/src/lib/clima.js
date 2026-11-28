import { claveDia } from './formato.js';

// Pronóstico del día de la orden con Open-Meteo (sin llave). Si falla, la orden se guarda igual.
export async function consultarClima(lat, lng, fechaIso) {
  const dia = claveDia(fechaIso);
  const params = new URLSearchParams({
    latitude: lat,
    longitude: lng,
    daily: 'temperature_2m_max,temperature_2m_min,precipitation_probability_max,wind_speed_10m_max',
    timezone: 'America/Chihuahua',
    start_date: dia,
    end_date: dia,
  });
  try {
    const r = await fetch(`https://api.open-meteo.com/v1/forecast?${params}`, {
      signal: AbortSignal.timeout(5000),
    });
    if (!r.ok) return { disponible: false, motivo: 'La fecha está fuera del rango del pronóstico' };
    const d = (await r.json()).daily;
    if (d?.temperature_2m_max?.[0] == null) return { disponible: false, motivo: 'Sin datos para esa fecha' };
    return {
      disponible: true,
      fecha: dia,
      tmax: d.temperature_2m_max[0],
      tmin: d.temperature_2m_min[0],
      lluvia: d.precipitation_probability_max?.[0] ?? null,
      viento: d.wind_speed_10m_max?.[0] ?? null,
      consultado_en: new Date().toISOString(),
    };
  } catch {
    return { disponible: false, motivo: 'Pronóstico no disponible' };
  }
}

export function alertasClima(p) {
  const alertas = [];
  if (!p?.disponible) return alertas;
  if (p.tmax > 38) alertas.push(`Calor extremo: máxima de ${p.tmax} °C`);
  if (p.tmin < 0) alertas.push(`Helada: mínima de ${p.tmin} °C`);
  return alertas;
}
