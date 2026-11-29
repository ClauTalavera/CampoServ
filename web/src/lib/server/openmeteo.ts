export type Pronostico = {
	disponible: boolean;
	tempMaxC: number | null;
	tempMinC: number | null;
	probabilidadLluvia: number | null;
	alertaExtremo: boolean;
	mensaje: string;
};

/**
 * Open-Meteo — sin llave. Si falla o la fecha está fuera de rango,
 * la orden se guarda igual con "Pronóstico no disponible".
 */
export async function fetchPronostico(
	latitud: number,
	longitud: number,
	fechaISO: string
): Promise<Pronostico> {
	const noDisponible: Pronostico = {
		disponible: false,
		tempMaxC: null,
		tempMinC: null,
		probabilidadLluvia: null,
		alertaExtremo: false,
		mensaje: 'Pronóstico no disponible'
	};

	try {
		const url = new URL('https://api.open-meteo.com/v1/forecast');
		url.searchParams.set('latitude', String(latitud));
		url.searchParams.set('longitude', String(longitud));
		url.searchParams.set('daily', 'temperature_2m_max,temperature_2m_min,precipitation_probability_max');
		url.searchParams.set('timezone', 'America/Chihuahua');
		url.searchParams.set('start_date', fechaISO);
		url.searchParams.set('end_date', fechaISO);

		const res = await fetch(url, { signal: AbortSignal.timeout(5000) });
		if (!res.ok) return noDisponible;

		const data = (await res.json()) as {
			daily?: {
				time?: string[];
				temperature_2m_max?: Array<number | null>;
				temperature_2m_min?: Array<number | null>;
				precipitation_probability_max?: Array<number | null>;
			};
		};

		const idx = data.daily?.time?.findIndex((d) => d === fechaISO) ?? -1;
		if (idx < 0) return noDisponible;

		const tempMaxC = data.daily?.temperature_2m_max?.[idx] ?? null;
		const tempMinC = data.daily?.temperature_2m_min?.[idx] ?? null;
		const probabilidadLluvia = data.daily?.precipitation_probability_max?.[idx] ?? null;

		if (tempMaxC == null && tempMinC == null) return noDisponible;

		const alertaExtremo =
			(tempMaxC != null && tempMaxC > 38) || (tempMinC != null && tempMinC < 0);

		return {
			disponible: true,
			tempMaxC,
			tempMinC,
			probabilidadLluvia,
			alertaExtremo,
			mensaje: alertaExtremo
				? 'Alerta: temperatura extrema (máx > 38 °C o mín < 0 °C)'
				: 'Pronóstico obtenido'
		};
	} catch {
		return noDisponible;
	}
}
