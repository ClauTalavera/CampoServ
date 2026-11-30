/**
 * HU-17 · Nager.Date (México).
 * Cache en memoria por año: una sola consulta por año de proceso.
 * Si la API falla, se regresa null y la orden se guarda sin aviso.
 */

export type Feriado = {
	date: string;
	localName: string;
	name: string;
};

/** year → lista (éxito). Los fallos no se cachean para permitir reintento. */
const cachePorAnio = new Map<number, Feriado[]>();

type NagerHoliday = {
	date?: string;
	localName?: string;
	name?: string;
};

export async function fetchFeriadosMexico(anio: number): Promise<Feriado[] | null> {
	const cached = cachePorAnio.get(anio);
	if (cached) return cached;

	try {
		const url = `https://date.nager.at/api/v3/PublicHolidays/${anio}/MX`;
		const res = await fetch(url, { signal: AbortSignal.timeout(5000) });
		if (!res.ok) return null;

		const raw = (await res.json()) as NagerHoliday[];
		if (!Array.isArray(raw)) return null;

		const lista: Feriado[] = raw
			.filter((h): h is NagerHoliday & { date: string } => Boolean(h?.date))
			.map((h) => ({
				date: h.date,
				localName: (h.localName || h.name || 'Feriado').trim(),
				name: (h.name || h.localName || 'Holiday').trim()
			}));

		cachePorAnio.set(anio, lista);
		return lista;
	} catch {
		return null;
	}
}

/** Mapa fecha ISO → nombre local, más los años que sí respondió la API. */
export async function mapaFeriadosMexico(anios: number[]): Promise<{
	porFecha: Record<string, string>;
	aniosDisponibles: number[];
}> {
	const porFecha: Record<string, string> = {};
	const aniosDisponibles: number[] = [];
	const unicos = [...new Set(anios.filter((y) => Number.isFinite(y)))];

	await Promise.all(
		unicos.map(async (anio) => {
			const lista = await fetchFeriadosMexico(anio);
			if (!lista) return;
			aniosDisponibles.push(anio);
			for (const f of lista) {
				porFecha[f.date] = f.localName;
			}
		})
	);

	return { porFecha, aniosDisponibles };
}

export function mensajeAvisoFeriado(fechaISO: string, nombreLocal: string): string {
	const [y, m, d] = fechaISO.split('-');
	if (!y || !m || !d) return `⚠️ Día feriado: ${nombreLocal}`;
	return `⚠️ El ${d}/${m}/${y} es día feriado: ${nombreLocal}`;
}

/** null = no feriado o API/cache sin datos. */
export async function avisoSiFeriado(fechaISO: string): Promise<string | null> {
	const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(fechaISO);
	if (!match) return null;

	const anio = Number(match[1]);
	const lista = await fetchFeriadosMexico(anio);
	if (!lista) return null;

	const feriado = lista.find((f) => f.date === fechaISO);
	if (!feriado) return null;

	return mensajeAvisoFeriado(fechaISO, feriado.localName);
}
