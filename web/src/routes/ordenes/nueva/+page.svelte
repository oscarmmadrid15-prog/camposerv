<script>
  import { onMount } from 'svelte';
  import { goto } from '$app/navigation';
  import { supabase } from '$lib/supabase.js';
  import { consultarClima, alertasClima } from '$lib/clima.js';

  let plantas = $state([]);
  let tecnicos = $state([]);
  let f = $state({ planta_id: '', tecnico_id: '', descripcion: '', fecha: '' });
  let error = $state('');
  let guardando = $state(false);

  onMount(async () => {
    const [p, t] = await Promise.all([
      supabase.from('plantas').select('id, nombre, cliente, latitud, longitud').order('nombre'),
      supabase.from('profiles').select('id, nombre').eq('rol', 'tecnico').order('nombre'),
    ]);
    plantas = p.data ?? [];
    tecnicos = t.data ?? [];
  });

  async function crear(e) {
    e.preventDefault();
    error = '';
    if (!f.planta_id || !f.tecnico_id) { error = 'Elige planta y técnico'; return; }
    if (f.descripcion.trim().length < 5) { error = 'Describe el trabajo a realizar'; return; }
    if (!f.fecha) { error = 'Elige la fecha y hora programada'; return; }
    const planta = plantas.find((p) => p.id === f.planta_id);
    const fechaIso = new Date(f.fecha).toISOString();
    guardando = true;
    // El clima nunca bloquea la creación: si falla se guarda como "no disponible".
    const pronostico = await consultarClima(planta.latitud, planta.longitud, fechaIso);
    const { data, error: err } = await supabase.from('ordenes').insert({
      planta_id: f.planta_id, tecnico_id: f.tecnico_id, descripcion: f.descripcion.trim(),
      fecha_programada: fechaIso, pronostico,
    }).select('id').single();
    guardando = false;
    if (err) { error = 'No se pudo crear la orden: ' + err.message; return; }
    goto(`/ordenes/${data.id}`);
  }
</script>

<h1 class="mb-4 text-xl font-semibold">Nueva orden de servicio</h1>
<form onsubmit={crear} class="card max-w-xl space-y-3">
  <div>
    <label class="label" for="p">Planta</label>
    <select id="p" class="input" bind:value={f.planta_id} required>
      <option value="">Selecciona…</option>
      {#each plantas as p}<option value={p.id}>{p.nombre} — {p.cliente}</option>{/each}
    </select>
    {#if !plantas.length}<p class="mt-1 text-xs text-amber-700">Primero registra una planta en la sección Plantas.</p>{/if}
  </div>
  <div>
    <label class="label" for="t">Técnico</label>
    <select id="t" class="input" bind:value={f.tecnico_id} required>
      <option value="">Selecciona…</option>
      {#each tecnicos as t}<option value={t.id}>{t.nombre}</option>{/each}
    </select>
  </div>
  <div>
    <label class="label" for="f">Fecha y hora programada</label>
    <input id="f" type="datetime-local" class="input" bind:value={f.fecha} required />
  </div>
  <div>
    <label class="label" for="d">Descripción del trabajo</label>
    <textarea id="d" rows="4" class="input" bind:value={f.descripcion} required></textarea>
  </div>
  {#if error}<p class="alerta border-red-200 bg-red-50 text-red-700">{error}</p>{/if}
  <div class="flex gap-2">
    <button class="btn btn-primary" disabled={guardando}>{guardando ? 'Creando…' : 'Crear orden'}</button>
    <a href="/ordenes" class="btn">Cancelar</a>
  </div>
</form>
