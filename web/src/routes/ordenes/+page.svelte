<script>
  import { onMount, onDestroy } from 'svelte';
  import { goto } from '$app/navigation';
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
  <div class="overflow-x-auto rounded-xl border border-slate-200 bg-white shadow-sm">
    <table class="w-full text-left text-sm">
      <thead class="bg-slate-50 text-xs uppercase text-slate-500">
        <tr>
          <th class="px-4 py-3">Folio</th>
          <th class="px-4 py-3">Planta</th>
          <th class="px-4 py-3">Técnico</th>
          <th class="px-4 py-3">Fecha</th>
          <th class="px-4 py-3">Estado</th>
          <th class="px-4 py-3">Reporte</th>
        </tr>
      </thead>
      <tbody>
        {#each visibles as o (o.id)}
          <tr class="cursor-pointer border-t border-slate-100 hover:bg-slate-50" onclick={() => goto('/ordenes/' + o.id)}>
            <td class="px-4 py-3 font-mono font-semibold"><a href="/ordenes/{o.id}">{folio(o.folio)}</a></td>
            <td class="px-4 py-3">{o.planta?.nombre}<div class="text-xs text-slate-500">{o.planta?.cliente}</div></td>
            <td class="px-4 py-3">{o.tecnico?.nombre}</td>
            <td class="px-4 py-3">{fechaHora(o.fecha_programada)}</td>
            <td class="px-4 py-3"><span class="badge {ESTADOS[o.estado].clase}">{ESTADOS[o.estado].texto}</span></td>
            <td class="px-4 py-3 text-xs {o.reporte_enviado_en ? 'text-green-700' : 'text-slate-500'}">
              {o.estado === 'COMPLETADA' ? (o.reporte_enviado_en ? 'Enviado' : 'Pendiente') : '—'}
            </td>
          </tr>
        {/each}
      </tbody>
    </table>
  </div>
{/if}
