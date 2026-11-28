<script>
  import { onMount } from 'svelte';
  import { supabase } from '$lib/supabase.js';
  import { tokenActual } from '$lib/session.svelte.js';
  import Mapa from '$lib/components/Mapa.svelte';

  let plantas = $state([]);
  let cargando = $state(true);
  let errorLista = $state('');
  const vacio = { id: null, nombre: '', cliente: '', correo_contacto: '', direccion: '', latitud: '', longitud: '', radio_m: 150 };
  let form = $state({ ...vacio });
  let abierto = $state(false);
  let msg = $state('');
  let error = $state('');
  let buscando = $state(false);
  let opciones = $state([]);
  let guardando = $state(false);

  async function cargar() {
    const { data, error: e } = await supabase.from('plantas').select('*').order('nombre');
    if (e) errorLista = 'No se pudieron cargar las plantas. Revisa tu conexión.';
    else { plantas = data; errorLista = ''; }
    cargando = false;
  }
  onMount(cargar);

  function nueva() { form = { ...vacio }; abierto = true; msg = error = ''; opciones = []; }
  function editar(p) { form = { ...p }; abierto = true; msg = error = ''; opciones = []; }

  async function ubicar() {
    error = msg = '';
    opciones = [];
    if (!form.direccion || form.direccion.trim().length < 5) { error = 'Escribe la dirección primero'; return; }
    buscando = true;
    try {
      const r = await fetch(`/api/geocodificar?q=${encodeURIComponent(form.direccion)}`, {
        headers: { Authorization: `Bearer ${await tokenActual()}` },
      });
      const d = await r.json();
      if (!r.ok) throw new Error(d.error);
      if (!d.resultados.length) { error = 'No se encontró esa dirección. Prueba con más detalle o captura las coordenadas a mano.'; return; }
      if (d.resultados.length === 1) elegir(d.resultados[0]); else opciones = d.resultados;
    } catch (e) {
      error = e.message || 'No se pudo ubicar la dirección';
    } finally { buscando = false; }
  }
  function elegir(o) { form.latitud = o.latitud; form.longitud = o.longitud; opciones = []; msg = 'Ubicación encontrada. Ajusta el punto en el mapa si hace falta.'; }

  async function guardar(e) {
    e.preventDefault();
    error = msg = '';
    const lat = Number(form.latitud), lng = Number(form.longitud);
    if (form.latitud === '' || form.longitud === '' || Number.isNaN(lat) || Number.isNaN(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180) {
      error = 'Las coordenadas son obligatorias y deben ser válidas (usa "Ubicar" o captúralas a mano)'; return;
    }
    const fila = {
      nombre: form.nombre.trim(), cliente: form.cliente.trim(), correo_contacto: form.correo_contacto.trim(),
      direccion: form.direccion.trim(), latitud: lat, longitud: lng, radio_m: Number(form.radio_m) || 150,
    };
    guardando = true;
    const { error: err } = form.id
      ? await supabase.from('plantas').update(fila).eq('id', form.id)
      : await supabase.from('plantas').insert(fila);
    guardando = false;
    if (err) { error = 'No se pudo guardar: ' + err.message; return; }
    abierto = false;
    await cargar();
  }
</script>

<div class="mb-4 flex items-center justify-between">
  <h1 class="text-xl font-semibold">Plantas</h1>
  <button class="btn btn-primary" onclick={nueva}>Nueva planta</button>
</div>

{#if abierto}
  <form onsubmit={guardar} class="card mb-6 grid gap-4 md:grid-cols-2">
    <div class="space-y-3">
      <div><label class="label" for="n">Nombre de la planta</label><input id="n" class="input" required bind:value={form.nombre} /></div>
      <div><label class="label" for="c">Cliente</label><input id="c" class="input" required bind:value={form.cliente} /></div>
      <div><label class="label" for="m">Correo de contacto (recibe el reporte)</label><input id="m" type="email" class="input" required bind:value={form.correo_contacto} /></div>
      <div>
        <label class="label" for="d">Dirección</label>
        <div class="flex gap-2">
          <input id="d" class="input" required bind:value={form.direccion} placeholder="Calle, número, colonia, Chihuahua" />
          <button type="button" class="btn" onclick={ubicar} disabled={buscando}>{buscando ? 'Buscando…' : 'Ubicar'}</button>
        </div>
      </div>
      {#if opciones.length}
        <ul class="rounded-lg border border-slate-200 text-sm">
          {#each opciones as o}
            <li><button type="button" class="w-full px-3 py-2 text-left hover:bg-slate-50" onclick={() => elegir(o)}>{o.nombre}</button></li>
          {/each}
        </ul>
      {/if}
      <div class="grid grid-cols-3 gap-2">
        <div><label class="label" for="la">Latitud</label><input id="la" class="input" bind:value={form.latitud} /></div>
        <div><label class="label" for="lo">Longitud</label><input id="lo" class="input" bind:value={form.longitud} /></div>
        <div><label class="label" for="r">Radio (m)</label><input id="r" type="number" min="20" class="input" bind:value={form.radio_m} /></div>
      </div>
      {#if error}<p class="alerta border-red-200 bg-red-50 text-red-700">{error}</p>{/if}
      {#if msg}<p class="alerta border-green-200 bg-green-50 text-green-700">{msg}</p>{/if}
      <div class="flex gap-2">
        <button class="btn btn-primary" disabled={guardando}>{guardando ? 'Guardando…' : 'Guardar planta'}</button>
        <button type="button" class="btn" onclick={() => (abierto = false)}>Cancelar</button>
      </div>
    </div>
    <div>
      <p class="label">Ubicación (haz clic en el mapa para ajustar)</p>
      <Mapa lat={form.latitud} lng={form.longitud} radio={form.radio_m}
            onPick={(la, lo) => { form.latitud = la; form.longitud = lo; }} alto="340px" />
    </div>
  </form>
{/if}

{#if cargando}
  <p class="text-slate-500">Cargando…</p>
{:else if errorLista}
  <p class="alerta border-red-200 bg-red-50 text-red-700">{errorLista} <button class="underline" onclick={cargar}>Reintentar</button></p>
{:else if !plantas.length}
  <p class="card text-slate-600">Aún no hay plantas. Crea la primera con "Nueva planta".</p>
{:else}
  <div class="grid gap-3 md:grid-cols-2">
    {#each plantas as p (p.id)}
      <div class="card">
        <div class="flex items-start justify-between gap-2">
          <div>
            <h2 class="font-semibold">{p.nombre}</h2>
            <p class="text-sm text-slate-600">{p.cliente} · {p.correo_contacto}</p>
            <p class="mt-1 text-sm">{p.direccion}</p>
            <p class="mt-1 text-xs text-slate-500">{p.latitud}, {p.longitud} · geocerca {p.radio_m} m</p>
          </div>
          <button class="btn" onclick={() => editar(p)}>Editar</button>
        </div>
      </div>
    {/each}
  </div>
{/if}
