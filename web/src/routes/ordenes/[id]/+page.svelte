<script>
  import { onMount, onDestroy } from 'svelte';
  import { page } from '$app/state';
  import { supabase } from '$lib/supabase.js';
  import { tokenActual } from '$lib/session.svelte.js';
  import { ESTADOS } from '$lib/estados.js';
  import { folio, fechaHora, duracion } from '$lib/formato.js';
  import { alertasClima } from '$lib/clima.js';
  import Mapa from '$lib/components/Mapa.svelte';

  const id = page.params.id;
  let o = $state(null);
  let fotos = $state([]);
  let error = $state('');
  let aviso = $state('');
  let enviando = $state(false);
  let destinatario = $state('');
  let motivo = $state('');
  let cancelando = $state(false);
  let canal;

  async function cargar() {
    const { data, error: e } = await supabase
      .from('ordenes')
      .select('*, planta:plantas(*), tecnico:profiles!ordenes_tecnico_id_fkey(nombre, email)')
      .eq('id', id).maybeSingle();
    if (e) { error = 'No se pudo cargar la orden. Revisa tu conexión.'; return; }
    if (!data) { error = 'La orden no existe'; return; }
    error = '';
    o = data;
    if (!destinatario) destinatario = data.reporte_destinatario || data.planta?.correo_contacto || '';
    const { data: ev } = await supabase.from('evidencias').select('id, etiqueta, storage_path').eq('orden_id', id);
    const lista = [];
    for (const x of ev ?? []) {
      const { data: s } = await supabase.storage.from('evidencias').createSignedUrl(x.storage_path, 3600);
      lista.push({ ...x, url: s?.signedUrl });
    }
    fotos = lista;
  }

  onMount(() => {
    cargar();
    canal = supabase.channel('orden-' + id)
      .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'ordenes', filter: `id=eq.${id}` }, cargar)
      .subscribe();
  });
  onDestroy(() => canal && supabase.removeChannel(canal));

  async function enviarReporte() {
    aviso = ''; error = ''; enviando = true;
    try {
      const r = await fetch('/api/enviar-reporte', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${await tokenActual()}` },
        body: JSON.stringify({ ordenId: id, destinatario }),
      });
      const d = await r.json();
      if (!r.ok) throw new Error(d.error);
      aviso = `Reporte enviado a ${d.destinatario}`;
    } catch (e) { error = e.message || 'No se pudo enviar el reporte'; }
    enviando = false;
    await cargar();
  }

  async function cancelar() {
    error = '';
    if (motivo.trim().length < 3) { error = 'Escribe el motivo de la cancelación'; return; }
    const { error: e } = await supabase.from('ordenes').update({ estado: 'CANCELADA', motivo_cancelacion: motivo.trim() }).eq('id', id);
    if (e) error = 'No se pudo cancelar: ' + e.message; else { cancelando = false; await cargar(); }
  }

  const alertas = $derived(o ? alertasClima(o.pronostico) : []);
  const antes = $derived(fotos.filter((f) => f.etiqueta === 'ANTES'));
  const despues = $derived(fotos.filter((f) => f.etiqueta === 'DESPUES'));
</script>

<a href="/ordenes" class="text-sm text-blue-700 hover:underline">← Volver al tablero</a>

{#if error && !o}
  <p class="alerta mt-4 border-red-200 bg-red-50 text-red-700">{error}</p>
{:else if !o}
  <p class="mt-4 text-slate-500">Cargando…</p>
{:else}
  <div class="mt-3 mb-4 flex flex-wrap items-center gap-3">
    <h1 class="text-xl font-semibold">Orden {folio(o.folio)}</h1>
    <span class="badge {ESTADOS[o.estado].clase}">{ESTADOS[o.estado].texto}</span>
  </div>

  {#each alertas as a}<p class="alerta mb-2 border-amber-300 bg-amber-50 text-amber-800">⚠ {a}</p>{/each}
  {#if error}<p class="alerta mb-3 border-red-200 bg-red-50 text-red-700">{error}</p>{/if}
  {#if aviso}<p class="alerta mb-3 border-green-200 bg-green-50 text-green-700">{aviso}</p>{/if}

  <div class="grid gap-4 md:grid-cols-2">
    <div class="card space-y-2 text-sm">
      <p><b>Planta:</b> {o.planta.nombre} ({o.planta.cliente})</p>
      <p><b>Dirección:</b> {o.planta.direccion}</p>
      <p><b>Técnico:</b> {o.tecnico?.nombre}</p>
      <p><b>Programada:</b> {fechaHora(o.fecha_programada)}</p>
      <p><b>Trabajo:</b> {o.descripcion}</p>
      <hr class="border-slate-200" />
      <p><b>Llegada:</b> {fechaHora(o.llegada_en)}
        {#if o.llegada_distancia_m != null}<span class="text-slate-500">(a {Math.round(o.llegada_distancia_m)} m de la planta)</span>{/if}</p>
      <p><b>Cierre:</b> {fechaHora(o.cierre_en)}
        {#if o.cierre_en}<span class="text-slate-500">· duración {duracion(o.llegada_en, o.cierre_en)}</span>{/if}</p>
      {#if o.notas}<p><b>Notas del técnico:</b> {o.notas}</p>{/if}
      {#if o.motivo_cancelacion}<p><b>Motivo de cancelación:</b> {o.motivo_cancelacion}</p>{/if}
      <hr class="border-slate-200" />
      {#if o.pronostico?.disponible}
        <p><b>Pronóstico ({o.pronostico.fecha}):</b> {o.pronostico.tmin}–{o.pronostico.tmax} °C
          · lluvia {o.pronostico.lluvia ?? '—'} % · viento {o.pronostico.viento ?? '—'} km/h</p>
      {:else}
        <p class="text-slate-500"><b>Pronóstico:</b> {o.pronostico?.motivo ?? 'No disponible'}</p>
      {/if}
    </div>
    <Mapa lat={o.planta.latitud} lng={o.planta.longitud} radio={o.planta.radio_m} alto="300px" />
  </div>

  {#if o.estado === 'ASIGNADA'}
    <div class="card mt-4">
      {#if !cancelando}
        <button class="btn btn-danger" onclick={() => (cancelando = true)}>Cancelar orden</button>
      {:else}
        <label class="label" for="mo">Motivo de la cancelación</label>
        <input id="mo" class="input mb-2" bind:value={motivo} />
        <div class="flex gap-2">
          <button class="btn btn-danger" onclick={cancelar}>Confirmar cancelación</button>
          <button class="btn" onclick={() => (cancelando = false)}>Volver</button>
        </div>
      {/if}
    </div>
  {/if}

  {#if fotos.length}
    <div class="mt-4 grid gap-4 md:grid-cols-2">
      {#each [['Antes', antes], ['Después', despues]] as [titulo, lista]}
        <div class="card">
          <h2 class="mb-2 font-semibold">{titulo}</h2>
          <div class="grid gap-2">
            {#each lista as f (f.id)}
              {#if f.url}<a href={f.url} target="_blank" rel="noreferrer"><img src={f.url} alt={titulo} class="w-full rounded-lg" /></a>{/if}
            {:else}<p class="text-sm text-slate-500">Sin fotos</p>{/each}
          </div>
        </div>
      {/each}
    </div>
  {/if}

  {#if o.estado === 'COMPLETADA'}
    <div class="card mt-4 max-w-xl">
      <h2 class="mb-2 font-semibold">Reporte al cliente</h2>
      <label class="label" for="dest">Enviar a</label>
      <input id="dest" type="email" class="input mb-2" bind:value={destinatario} />
      <button class="btn btn-primary" disabled={enviando} onclick={enviarReporte}>
        {enviando ? 'Enviando…' : o.reporte_enviado_en ? 'Reenviar reporte' : 'Enviar reporte al cliente'}
      </button>
      {#if o.reporte_enviado_en}
        <p class="mt-2 text-sm text-green-700">Enviado a {o.reporte_destinatario} el {fechaHora(o.reporte_enviado_en)}</p>
      {:else if o.reporte_error}
        <p class="mt-2 text-sm text-red-700">Último intento fallido: {o.reporte_error}</p>
      {/if}
    </div>
  {/if}
{/if}
