import { redirect } from '@sveltejs/kit';
import type { EstadoOrden, Orden, Perfil, Planta } from '#lib/types';
import type { PageServerLoad } from './$types';

export type OrdenTablero = Orden & {
	planta: Pick<Planta, 'id' | 'nombre' | 'cliente'> | null;
	tecnico: Pick<Perfil, 'id' | 'nombre'> | null;
};

export const load: PageServerLoad = async ({ parent, url, locals: { supabase }, depends }) => {
	const { session, perfil } = await parent();

	if (!session || !perfil) {
		redirect(303, '/login');
	}

	if (perfil.rol !== 'COORDINADOR') {
		redirect(303, '/login?aviso=tecnico');
	}

	depends('tablero:ordenes');

	const filtro = url.searchParams.get('estado') as EstadoOrden | null;

	let query = supabase
		.from('ordenes')
		.select(
			`
			*,
			planta:plantas(id, nombre, cliente),
			tecnico:perfiles!tecnico_id(id, nombre)
		`
		)
		.order('fecha_programada', { ascending: false })
		.order('created_at', { ascending: false });

	if (filtro) {
		query = query.eq('estado', filtro);
	}

	const { data: ordenes, error } = await query;

	return {
		perfil,
		creada: url.searchParams.get('creada'),
		alertaClima: url.searchParams.get('alerta_clima') === '1',
		climaNoDisponible: url.searchParams.get('clima') === 'na',
		avisoFeriado: url.searchParams.get('aviso_feriado'),
		filtro,
		ordenes: (ordenes ?? []) as OrdenTablero[],
		error: error?.message ?? null
	};
};
