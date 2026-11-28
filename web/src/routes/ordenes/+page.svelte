<script>
  import { onMount, onDestroy } from 'svelte';
  import { supabase } from '$lib/supabase.js';
  import { ESTADOS } from '$lib/estados.js';
  import { folio, fechaHora } from '$lib/formato.js';

  let ordenes = $state([]);
  let cargando = $state(true);
  let error = $state('');
  let filtro = $state('TODAS');
  let canal;

  async function cargar() {
    const { data, error: e } = await supabase
      .from('ordenes')
      .select('id, folio, estado, fecha_programada, descripcion, reporte_enviado_en, planta:plantas(nombre, cliente), tecnico:profiles!ordenes_tecnico_id_fkey(nombre)')
      .order('fecha_programada', { ascending: false });
    if (e) error = 'No se pudieron cargar las órdenes. Revisa tu conexión.';
    else { ordenes = data; error = ''; }
    cargando = false;
  }

  onMount(() => {
    cargar();
    // Tiempo real: cualquier cambio en órdenes refresca el tablero sin recargar la página.
    canal = supabase.channel('tablero-ordenes')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'ordenes' }, cargar)
      .subscribe();
  });
  onDestroy(() => canal && supabase.removeChannel(canal));

  const visibles = $derived(filtro === 'TODAS' ? ordenes : ordenes.filter((o) => o.estado === filtro));
  const cuenta = (e) => ordenes.filter((o) => o.estado === e).length;
</script>

<div class="mb-4 flex flex-wrap items-center justify-between gap-2">
  <h1 class="text-xl font-semibold">Órdenes de servicio</h1>
  <a href="/ordenes/nueva" class="btn btn-primary">Nueva orden</a>
</div>

<div class="mb-4 flex flex-wrap gap-2 text-sm">
  <button class="btn {filtro === 'TODAS' ? 'btn-primary' : ''}" onclick={() => (filtro = 'TODAS')}>Todas ({ordenes.length})</button>
  {#each Object.entries(ESTADOS) as [clave, e]}
    <button class="btn {filtro === clave ? 'btn-primary' : ''}" onclick={() => (filtro = clave)}>{e.texto} ({cuenta(clave)})</button>
  {/each}
</div>

{#if cargando}
  <p class="text-slate-500">Cargando…</p>
{:else if error}
  <p class="alerta border-red-200 bg-red-50 text-red-700">{error} <button class="underline" onclick={cargar}>Reintentar</button></p>
{:else if !visibles.length}
  <p class="card text-slate-600">No hay órdenes en esta vista.</p>
{:else}
  <div class="grid gap-3 md:grid-cols-2 lg:grid-cols-3">
    {#each visibles as o (o.id)}
      <a href="/ordenes/{o.id}" class="card block hover:border-blue-400">
        <div class="mb-2 flex items-center justify-between">
          <span class="font-mono text-sm font-semibold">{folio(o.folio)}</span>
          <span class="badge {ESTADOS[o.estado].clase}">{ESTADOS[o.estado].texto}</span>
        </div>
        <p class="font-medium">{o.planta?.nombre}</p>
        <p class="text-sm text-slate-600">{o.planta?.cliente}</p>
        <p class="mt-2 line-clamp-2 text-sm">{o.descripcion}</p>
        <p class="mt-2 text-xs text-slate-500">Técnico: {o.tecnico?.nombre} · {fechaHora(o.fecha_programada)}</p>
        {#if o.estado === 'COMPLETADA'}
          <p class="mt-1 text-xs {o.reporte_enviado_en ? 'text-green-700' : 'text-amber-700'}">
            {o.reporte_enviado_en ? 'Reporte enviado' : 'Reporte pendiente de enviar'}
          </p>
        {/if}
      </a>
    {/each}
  </div>
{/if}
