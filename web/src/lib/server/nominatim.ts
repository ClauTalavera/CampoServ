import { CHIHUAHUA_VIEWBOX } from '#lib/geo';

export type GeocodeResult = {
	latitud: number;
	longitud: number;
	displayName: string;
};

type NominatimItem = { lat: string; lon: string; display_name: string };

/** Caja aprox. del área urbana de Chihuahua capital (filtra Ciudad Juárez, etc.) */
const CHI_MIN_LAT = 28.45;
const CHI_MAX_LAT = 28.85;
const CHI_MIN_LNG = -106.25;
const CHI_MAX_LNG = -105.85;

/**
 * Nominatim (OpenStreetMap) — búsqueda robusta para direcciones locales.
 * Si el número exacto no existe en OSM, cae a calle / colonia / ciudad.
 */
export async function geocodeAddress(direccion: string): Promise<GeocodeResult[]> {
	const base = direccion.trim();
	if (!base) return [];

	const queries = buildQueries(base);
	const seen = new Set<string>();
	const collected: GeocodeResult[] = [];

	for (let i = 0; i < queries.length; i++) {
		if (i > 0) await pause(1100);

		const batch = await searchNominatim(queries[i], true);
		for (const item of batch) {
			const key = `${item.latitud.toFixed(5)},${item.longitud.toFixed(5)}`;
			if (seen.has(key)) continue;
			seen.add(key);
			collected.push(item);
		}

		const locales = collected.filter(inChihuahuaCity);
		if (locales.length > 0) {
			return rankChihuahua(locales).slice(0, 5);
		}
	}

	return rankChihuahua(collected).slice(0, 5);
}

function buildQueries(direccion: string): string[] {
	const raw = direccion.trim();
	const parts = raw
		.split(',')
		.map((p) => p.trim())
		.filter(Boolean);

	const withoutNumber = raw.replace(/\b\d{3,5}\b/g, ' ').replace(/\s+/g, ' ').trim();
	const streetLike = parts.find((p) => /requena|calle|av\.?|avenida|blvd|boulevard|privada|cerrada/i.test(p));
	const streetClean = streetLike
		? streetLike.replace(/\b\d{3,5}\b/g, ' ').replace(/\s+/g, ' ').trim()
		: '';
	const coloniaLike = [...parts]
		.reverse()
		.find(
			(p) =>
				!/^chihuahua$/i.test(p) &&
				!/mexico|méxico/i.test(p) &&
				!/requena|calle|av\.?|avenida/i.test(p)
		);

	const queries: string[] = [];

	// 1) Texto completo tal cual
	queries.push(raw);

	// 2) Sin número de casa (OSM casi nunca tiene el 13411)
	if (withoutNumber && withoutNumber.toLowerCase() !== raw.toLowerCase()) {
		queries.push(withoutNumber);
	}

	// 3) Calle + ciudad
	if (streetClean) {
		queries.push(`${streetClean}, Chihuahua, Chihuahua, Mexico`);
		queries.push(`Calle ${streetClean}, Chihuahua, Mexico`);
	}

	// 4) Colonia / fraccionamiento + ciudad
	if (coloniaLike) {
		queries.push(`${coloniaLike}, Chihuahua, Chihuahua, Mexico`);
		queries.push(`${coloniaLike}, Chihuahua`);
	}

	// 5) Calle + colonia + ciudad
	if (streetClean && coloniaLike) {
		queries.push(`${streetClean}, ${coloniaLike}, Chihuahua, Mexico`);
	}

	// 6) Ciudad como respaldo final
	queries.push('Chihuahua, Chihuahua, Mexico');

	return [...new Set(queries.map((q) => q.trim()).filter(Boolean))];
}

async function searchNominatim(q: string, useViewbox: boolean): Promise<GeocodeResult[]> {
	const url = new URL('https://nominatim.openstreetmap.org/search');
	url.searchParams.set('q', q);
	url.searchParams.set('format', 'json');
	url.searchParams.set('limit', '5');
	url.searchParams.set('countrycodes', 'mx');
	if (useViewbox) {
		url.searchParams.set('viewbox', CHIHUAHUA_VIEWBOX);
		url.searchParams.set('bounded', '1');
	}

	try {
		const res = await fetch(url, {
			headers: {
				Accept: 'application/json',
				'User-Agent': 'CampoServ/1.0 (SINSA-Chihuahua; contacto-academico-UACH)'
			},
			signal: AbortSignal.timeout(10000)
		});

		if (!res.ok) return [];
		const data = (await res.json()) as NominatimItem[];
		if (!Array.isArray(data) || !data.length) return [];

		return data.map((item) => ({
			latitud: Number(item.lat),
			longitud: Number(item.lon),
			displayName: item.display_name
		}));
	} catch {
		return [];
	}
}

function inChihuahuaCity(p: GeocodeResult) {
	return (
		p.latitud >= CHI_MIN_LAT &&
		p.latitud <= CHI_MAX_LAT &&
		p.longitud >= CHI_MIN_LNG &&
		p.longitud <= CHI_MAX_LNG
	);
}

function rankChihuahua(results: GeocodeResult[]): GeocodeResult[] {
	const centro = { lat: 28.6353, lng: -106.0889 };
	return [...results].sort((a, b) => dist(a, centro) - dist(b, centro));
}

function dist(p: { latitud: number; longitud: number }, c: { lat: number; lng: number }) {
	const dLat = p.latitud - c.lat;
	const dLng = p.longitud - c.lng;
	return dLat * dLat + dLng * dLng;
}

function pause(ms: number) {
	return new Promise((resolve) => setTimeout(resolve, ms));
}
