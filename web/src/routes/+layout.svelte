<script>
  import '../app.css';
  import { onMount } from 'svelte';
  import { goto } from '$app/navigation';
  import { page } from '$app/state';
  import { session, cargarSesion, cerrarSesion } from '$lib/session.svelte.js';

  let { children } = $props();
  onMount(cargarSesion);

  const esLogin = $derived(page.url.pathname.startsWith('/login'));

  $effect(() => {
    if (!session.listo) return;
    if (!session.user && !esLogin) goto('/login');
    if (session.user && esLogin && session.perfil?.rol === 'coordinador') goto('/ordenes');
  });

  async function salir() { await cerrarSesion(); goto('/login'); }
  const liga = (ruta) => (page.url.pathname.startsWith(ruta) ? 'bg-blue-700 text-white' : 'text-slate-700 hover:bg-slate-100');
</script>

{#if !session.listo}
  <p class="p-8 text-center text-slate-500">Cargando…</p>
{:else if esLogin}
  {@render children()}
{:else if session.user && session.perfil?.rol !== 'coordinador'}
  <div class="mx-auto mt-24 max-w-md card text-center">
    <h1 class="mb-2 text-lg font-semibold">Acceso solo para coordinadores</h1>
    <p class="mb-4 text-sm text-slate-600">Los técnicos usan la aplicación móvil de CampoServ.</p>
    <button class="btn" onclick={salir}>Cerrar sesión</button>
  </div>
{:else if session.user}
  <header class="border-b border-slate-200 bg-white">
    <div class="mx-auto flex max-w-6xl items-center gap-3 px-4 py-3">
      <a href="/ordenes" class="mr-4 text-lg font-bold text-blue-700">CampoServ</a>
      <nav class="flex gap-1 text-sm font-medium">
        <a href="/ordenes" class="rounded-lg px-3 py-1.5 {liga('/ordenes')}">Órdenes</a>
        <a href="/plantas" class="rounded-lg px-3 py-1.5 {liga('/plantas')}">Plantas</a>
      </nav>
      <div class="ml-auto flex items-center gap-3 text-sm">
        <span class="hidden text-slate-600 sm:inline">{session.perfil?.nombre}</span>
        <button class="btn" onclick={salir}>Salir</button>
      </div>
    </div>
  </header>
  <main class="mx-auto max-w-6xl p-4">{@render children()}</main>
{/if}
