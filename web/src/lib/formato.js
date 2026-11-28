// Formato de México: dd/mm/aaaa, zona horaria America/Chihuahua.
const TZ = 'America/Chihuahua';

export const folio = (n) => `OS-${String(n).padStart(4, '0')}`;

export function fechaHora(iso) {
  if (!iso) return '—';
  return new Intl.DateTimeFormat('es-MX', {
    timeZone: TZ, day: '2-digit', month: '2-digit', year: 'numeric',
    hour: '2-digit', minute: '2-digit', hour12: false,
  }).format(new Date(iso)).replace(',', '');
}

export function soloFecha(iso) {
  if (!iso) return '—';
  return new Intl.DateTimeFormat('es-MX', {
    timeZone: TZ, day: '2-digit', month: '2-digit', year: 'numeric',
  }).format(new Date(iso));
}

// "2026-12-04" en la zona de Chihuahua (para consultar el clima del día).
export function claveDia(iso) {
  return new Intl.DateTimeFormat('en-CA', { timeZone: TZ }).format(new Date(iso));
}

export function duracion(desdeIso, hastaIso) {
  if (!desdeIso || !hastaIso) return '—';
  const min = Math.round((new Date(hastaIso) - new Date(desdeIso)) / 60000);
  return min < 60 ? `${min} min` : `${Math.floor(min / 60)} h ${min % 60} min`;
}
