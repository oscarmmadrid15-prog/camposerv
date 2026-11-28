import { supabase } from './supabase.js';

// Estado global de la sesión: usuario de Auth + perfil (nombre y rol).
export const session = $state({ user: null, perfil: null, listo: false });

async function aplicar(s) {
  session.user = s?.user ?? null;
  session.perfil = null;
  if (s?.user) {
    const { data } = await supabase
      .from('profiles')
      .select('id, nombre, email, rol')
      .eq('id', s.user.id)
      .single();
    session.perfil = data;
  }
  session.listo = true;
}

let iniciada = false;
export async function cargarSesion() {
  if (iniciada) return;
  iniciada = true;
  const { data } = await supabase.auth.getSession();
  await aplicar(data.session);
  // No se hacen consultas dentro del callback (puede bloquear a supabase-js): se difiere.
  supabase.auth.onAuthStateChange((_evento, s) => setTimeout(() => aplicar(s), 0));
}

export async function iniciarSesion(email, password) {
  const { error } = await supabase.auth.signInWithPassword({ email, password });
  if (error) throw new Error('Correo o contraseña incorrectos');
}

export async function cerrarSesion() {
  await supabase.auth.signOut();
}

export async function tokenActual() {
  const { data } = await supabase.auth.getSession();
  return data.session?.access_token ?? '';
}
