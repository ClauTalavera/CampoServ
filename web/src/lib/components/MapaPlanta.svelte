<script lang="ts">
	import { onDestroy, onMount } from 'svelte';
	import type { Map as LeafletMap, Circle, Marker } from 'leaflet';
	import { CHIHUAHUA_CENTER } from '#lib/geo';

	type Props = {
		latitud?: number | null;
		longitud?: number | null;
		/** Se incrementa al elegir un resultado para forzar centrado del mapa */
		focusSeq?: number;
		radioMetros?: number;
		altura?: string;
		editable?: boolean;
		onCoordsChange?: (lat: number, lng: number) => void;
	};

	let {
		latitud = null,
		longitud = null,
		focusSeq = 0,
		radioMetros = 150,
		altura = '360px',
		editable = false,
		onCoordsChange
	}: Props = $props();

	let mapEl: HTMLDivElement | undefined = $state();
	let map: LeafletMap | undefined;
	let marker: Marker | undefined;
	let circle: Circle | undefined;
	let L: typeof import('leaflet') | undefined;
	let listo = false;

	onMount(async () => {
		L = await import('leaflet');
		if (!mapEl || !L) return;

		const inicio = puntoValido(latitud, longitud)
			? ([latitud!, longitud!] as [number, number])
			: ([CHIHUAHUA_CENTER.lat, CHIHUAHUA_CENTER.lng] as [number, number]);

		map = L.map(mapEl).setView(inicio, puntoValido(latitud, longitud) ? 16 : 12);
		L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
			attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
			maxZoom: 19
		}).addTo(map);

		if (puntoValido(latitud, longitud)) {
			aplicarPosicion(latitud!, longitud!, false);
		}

		if (editable) {
			map.on('click', (e) => {
				aplicarPosicion(e.latlng.lat, e.latlng.lng, true);
			});
		}

		listo = true;
		setTimeout(() => map?.invalidateSize(), 80);
	});

	onDestroy(() => {
		map?.remove();
	});

	$effect(() => {
		// Dependencias explícitas
		const lat = latitud;
		const lng = longitud;
		const seq = focusSeq;

		if (!listo || !map || !L) return;
		if (!puntoValido(lat, lng)) return;

		console.log('[MapaPlanta] actualizando posición', { lat, lng, focusSeq: seq });
		aplicarPosicion(lat!, lng!, false);
	});

	function puntoValido(lat: number | null | undefined, lng: number | null | undefined) {
		return (
			lat != null &&
			lng != null &&
			Number.isFinite(lat) &&
			Number.isFinite(lng) &&
			Math.abs(lat) <= 90 &&
			Math.abs(lng) <= 180
		);
	}

	function markerIcon() {
		return L!.divIcon({
			className: 'camposerv-pin',
			html: '<span class="camposerv-pin__dot"></span>',
			iconSize: [22, 22],
			iconAnchor: [11, 11]
		});
	}

	function aplicarPosicion(lat: number, lng: number, notificar: boolean) {
		if (!map || !L) return;

		// Leaflet usa [lat, lng] — no invertir
		const punto: [number, number] = [lat, lng];

		if (!marker) {
			marker = L.marker(punto, {
				draggable: editable,
				icon: markerIcon()
			}).addTo(map);

			if (editable) {
				marker.on('drag', () => {
					const p = marker!.getLatLng();
					moverGeocerca(p.lat, p.lng);
				});
				marker.on('dragend', () => {
					const p = marker!.getLatLng();
					moverGeocerca(p.lat, p.lng);
					onCoordsChange?.(p.lat, p.lng);
				});
			}
		} else {
			marker.setLatLng(punto);
		}

		moverGeocerca(lat, lng);
		map.flyTo(punto, 16, { duration: 0.6 });
		setTimeout(() => map?.invalidateSize(), 50);

		if (notificar) {
			onCoordsChange?.(lat, lng);
		}
	}

	function moverGeocerca(lat: number, lng: number) {
		if (!map || !L) return;
		const punto: [number, number] = [lat, lng];
		if (!circle) {
			circle = L.circle(punto, {
				radius: radioMetros,
				color: '#8cc63f',
				fillColor: '#8cc63f',
				fillOpacity: 0.2,
				weight: 2
			}).addTo(map);
		} else {
			circle.setLatLng(punto);
			circle.setRadius(radioMetros);
		}
	}
</script>

<div class="overflow-hidden rounded-xl ring-1 ring-[var(--sinsa-navy)]/15">
	<div bind:this={mapEl} style={`height: ${altura}; width: 100%;`}></div>
	<p class="bg-white px-3 py-2 text-xs text-[var(--sinsa-grey)]">
		Mapa © OpenStreetMap · Geocerca {radioMetros} m
		{#if editable}
			· Elige un resultado o haz clic / arrastra el marcador
		{/if}
	</p>
</div>

<style>
	:global(.camposerv-pin) {
		background: transparent;
		border: none;
	}
	:global(.camposerv-pin__dot) {
		display: block;
		width: 18px;
		height: 18px;
		border-radius: 999px;
		background: #002d5a;
		border: 3px solid #8cc63f;
		box-shadow: 0 1px 4px rgb(0 0 0 / 35%);
	}
</style>
