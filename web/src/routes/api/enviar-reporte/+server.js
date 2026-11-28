import { json } from '@sveltejs/kit';
import { env } from '$env/dynamic/private';
import { exigirCoordinador } from '$lib/server/auth.js';
import { fechaHora, folio, duracion } from '$lib/formato.js';

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

export async function POST({ request }) {
  const ok = await exigirCoordinador(request);
  if (ok.status) return json({ error: ok.mensaje }, { status: ok.status });
  const { supabase } = ok;

  const { ordenId, destinatario } = await request.json().catch(() => ({}));
  if (!ordenId) return json({ error: 'Falta la orden' }, { status: 400 });

  // Todo se lee con el token del coordinador: RLS decide qué puede ver.
  const { data: orden, error } = await supabase
    .from('ordenes')
    .select('*, planta:plantas(*), tecnico:profiles!ordenes_tecnico_id_fkey(nombre, email)')
    .eq('id', ordenId)
    .single();
  if (error || !orden) return json({ error: 'No se encontró la orden' }, { status: 404 });
  if (orden.estado !== 'COMPLETADA') return json({ error: 'Solo se envía el reporte de órdenes completadas' }, { status: 409 });

  const para = (destinatario || orden.planta?.correo_contacto || '').trim();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(para)) return json({ error: 'Correo del destinatario inválido' }, { status: 400 });

  const { data: evid } = await supabase.from('evidencias').select('etiqueta, storage_path').eq('orden_id', ordenId);
  const urls = [];
  for (const e of evid ?? []) {
    const { data } = await supabase.storage.from('evidencias').createSignedUrl(e.storage_path, 60 * 60 * 24 * 7);
    if (data?.signedUrl) urls.push({ etiqueta: e.etiqueta, url: data.signedUrl });
  }
  const bloque = (et) => urls.filter((u) => u.etiqueta === et)
    .map((u) => `<p><img src="${esc(u.url)}" alt="${et}" style="max-width:480px;border-radius:8px"></p>`).join('');

  const html = `
  <div style="font-family:Arial,sans-serif;max-width:640px;margin:auto;color:#0f172a">
    <h2 style="color:#1d4ed8">Reporte de servicio ${folio(orden.folio)}</h2>
    <p><b>Planta:</b> ${esc(orden.planta?.nombre)} (${esc(orden.planta?.cliente)})<br>
       <b>Dirección:</b> ${esc(orden.planta?.direccion)}<br>
       <b>Técnico:</b> ${esc(orden.tecnico?.nombre)}<br>
       <b>Llegada:</b> ${fechaHora(orden.llegada_en)}<br>
       <b>Cierre:</b> ${fechaHora(orden.cierre_en)} (${duracion(orden.llegada_en, orden.cierre_en)})</p>
    <h3>Trabajo solicitado</h3><p>${esc(orden.descripcion)}</p>
    <h3>Notas del técnico</h3><p>${esc(orden.notas)}</p>
    <h3>Antes</h3>${bloque('ANTES') || '<p>Sin fotos</p>'}
    <h3>Después</h3>${bloque('DESPUES') || '<p>Sin fotos</p>'}
    <p style="color:#64748b;font-size:12px">Las fotos están disponibles por 7 días. Enviado por CampoServ.</p>
  </div>`;

  let fallo = null;
  if (!env.RESEND_API_KEY) {
    fallo = 'El servicio de correo no está configurado en el servidor';
  } else {
    try {
      const r = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          from: env.REPORT_FROM || 'CampoServ <onboarding@resend.dev>',
          to: [para],
          subject: `Reporte de servicio ${folio(orden.folio)} - ${orden.planta?.nombre}`,
          html,
        }),
        signal: AbortSignal.timeout(15000),
      });
      if (!r.ok) fallo = `El proveedor de correo rechazó el envío (${r.status}): ${(await r.text()).slice(0, 200)}`;
    } catch {
      fallo = 'No se pudo contactar al proveedor de correo';
    }
  }

  const cambios = fallo
    ? { reporte_error: fallo, reporte_destinatario: para }
    : { reporte_enviado_en: new Date().toISOString(), reporte_destinatario: para, reporte_error: null };
  await supabase.from('ordenes').update(cambios).eq('id', ordenId);

  if (fallo) return json({ error: fallo }, { status: 502 });
  return json({ ok: true, destinatario: para });
}
