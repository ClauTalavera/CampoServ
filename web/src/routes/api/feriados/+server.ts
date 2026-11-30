import { json } from '@sveltejs/kit';
import { fetchFeriadosMexico, mensajeAvisoFeriado } from '#lib/server/feriados';
import type { RequestHandler } from './$types';

/** HU-17: consulta feriados MX (con cache por año). ?fecha=YYYY-MM-DD */
export const GET: RequestHandler = async ({ url, locals: { safeGetSession } }) => {
	const { session } = await safeGetSession();
	if (!session) {
		return json({ error: 'No autenticado' }, { status: 401 });
	}

	const fecha = String(url.searchParams.get('fecha') ?? '').trim();
	const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(fecha);
	if (!match) {
		return json({ aviso: null, disponible: false });
	}

	const anio = Number(match[1]);
	const lista = await fetchFeriadosMexico(anio);
	if (!lista) {
		return json({ aviso: null, disponible: false });
	}

	const feriado = lista.find((f) => f.date === fecha);
	return json({
		disponible: true,
		aviso: feriado ? mensajeAvisoFeriado(fecha, feriado.localName) : null
	});
};
