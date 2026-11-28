<script>
  import { goto } from '$app/navigation';
  import { iniciarSesion, session } from '$lib/session.svelte.js';

  let email = $state('');
  let password = $state('');
  let error = $state('');
  let cargando = $state(false);

  async function enviar(e) {
    e.preventDefault();
    error = '';
    cargando = true;
    try {
      await iniciarSesion(email.trim(), password);
      // El layout redirige cuando el perfil carga; si no es coordinador mostrará el aviso.
      goto('/ordenes');
    } catch (err) {
      error = err.message;
    } finally {
      cargando = false;
    }
  }
</script>

<div class="mx-auto mt-24 w-full max-w-sm card">
  <h1 class="mb-1 text-2xl font-bold text-blue-700">CampoServ</h1>
  <p class="mb-4 text-sm text-slate-600">Panel del coordinador</p>
  <form onsubmit={enviar} class="space-y-3">
    <div>
      <label class="label" for="email">Correo</label>
      <input id="email" class="input" type="email" autocomplete="username" required bind:value={email} />
    </div>
    <div>
      <label class="label" for="pw">Contraseña</label>
      <input id="pw" class="input" type="password" autocomplete="current-password" required bind:value={password} />
    </div>
    {#if error}<p class="alerta border-red-200 bg-red-50 text-red-700">{error}</p>{/if}
    <button class="btn btn-primary w-full" disabled={cargando}>{cargando ? 'Entrando…' : 'Entrar'}</button>
  </form>
</div>
