import { createClient } from '@supabase/supabase-js';
import { PUBLIC_SUPABASE_URL, PUBLIC_SUPABASE_ANON_KEY } from '$env/static/public';

// Cliente de Supabase que actúa con el token del usuario que llama: las políticas RLS siguen aplicando.
export function clienteDe(request) {
  const auth = request.headers.get('authorization') ?? '';
  if (!auth.startsWith('Bearer ')) return null;
  return createClient(PUBLIC_SUPABASE_URL, PUBLIC_SUPABASE_ANON_KEY, {
    global: { headers: { Authorization: auth } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

// Las rutas del servidor solo atienden al coordinador (se verifica en la base de datos).
export async function exigirCoordinador(request) {
  const supabase = clienteDe(request);
  if (!supabase) return { status: 401, mensaje: 'Sesión requerida' };
  const { data, error } = await supabase.rpc('mi_rol');
  if (error || data !== 'coordinador') return { status: 403, mensaje: 'No tienes permiso' };
  return { supabase };
}
