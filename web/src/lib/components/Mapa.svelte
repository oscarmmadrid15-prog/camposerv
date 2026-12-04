<script>
  import { onMount } from 'svelte';
  import 'leaflet/dist/leaflet.css';
  import iconUrl from 'leaflet/dist/images/marker-icon.png';
  import iconRetinaUrl from 'leaflet/dist/images/marker-icon-2x.png';
  import shadowUrl from 'leaflet/dist/images/marker-shadow.png';

  // Mapa OSM con marcador y círculo de geocerca. Si se pasa onPick, el clic en el mapa elige coordenadas.
  let { lat = null, lng = null, radio = 150, onPick = null, alto = '260px' } = $props();
  let el;
  let L, mapa, marcador, circulo;

  function pintar() {
    if (!mapa) return;
    if (lat == null || lng == null || Number.isNaN(+lat) || Number.isNaN(+lng)) return;
    const p = [+lat, +lng];
    if (!marcador) marcador = L.marker(p).addTo(mapa); else marcador.setLatLng(p);
    if (!circulo) circulo = L.circle(p, { radius: +radio || 150, color: '#1d4ed8', fillOpacity: 0.12 }).addTo(mapa);
    else { circulo.setLatLng(p); circulo.setRadius(+radio || 150); }
    mapa.setView(p, Math.max(mapa.getZoom(), 16));
  }

  onMount(async () => {
    L = (await import('leaflet')).default;
    L.Icon.Default.mergeOptions({ iconUrl, iconRetinaUrl, shadowUrl });
    mapa = L.map(el).setView([28.6353, -106.0889], 12); // Chihuahua, Chih.
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; Colaboradores de <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
    }).addTo(mapa);
    if (onPick) mapa.on('click', (e) => onPick(+e.latlng.lat.toFixed(6), +e.latlng.lng.toFixed(6)));
    pintar();
    return () => mapa.remove();
  });

  $effect(() => { lat; lng; radio; pintar(); });
</script>

<div bind:this={el} style="height:{alto}" class="z-0 w-full rounded-lg border border-slate-300"></div>
