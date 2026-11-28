import { json } from '@sveltejs/kit';
import { env } from '$env/dynamic/private';
import { exigirCoordinador } from '$lib/server/auth.js';

// Proxy de Nominatim: el navegador no puede fijar User-Agent y la política de uso lo exige.
// Límite de 1 petición/segundo (instancia única; suficiente para el uso de un coordinador).
let ultima = 0;

export async function GET({ request, url }) {
  const ok = await exigirCoordinador(request);
  if (ok.status) return json({ error: ok.mensaje }, { status: ok.status });

  const q = (url.searchParams.get('q') ?? '').trim();
  if (q.length < 5) return json({ error: 'Escribe una dirección más completa' }, { status: 400 });

  const espera = ultima + 1100 - Date.now();
  if (espera > 0) await new Promise((r) => setTimeout(r, espera));
  ultima = Date.now();

  const params = new URLSearchParams({ q, format: 'jsonv2', limit: '5', countrycodes: 'mx', addressdetails: '0' });
  try {
    const r = await fetch(`https://nominatim.openstreetmap.org/search?${params}`, {
      headers: {
        'User-Agent': `CampoServ/1.0 (${env.NOMINATIM_CONTACT || 'proyecto academico'})`,
        'Accept-Language': 'es',
      },
      signal: AbortSignal.timeout(8000),
    });
    if (!r.ok) return json({ error: 'El servicio de mapas no respondió. Captura las coordenadas a mano.' }, { status: 502 });
    const datos = await r.json();
    return json({
      resultados: datos.map((d) => ({ nombre: d.display_name, latitud: Number(d.lat), longitud: Number(d.lon) })),
    });
  } catch {
    return json({ error: 'El servicio de mapas no está disponible. Captura las coordenadas a mano.' }, { status: 504 });
  }
}
