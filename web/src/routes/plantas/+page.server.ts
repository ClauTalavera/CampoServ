import { requireCoordinador } from '#lib/server/guard';
import type { Planta } from '#lib/types';
import type { PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ parent, locals: { supabase } }) => {
	const { session, perfil } = await parent();
	requireCoordinador(session, perfil);

	const { data: plantas, error } = await supabase
		.from('plantas')
		.select('*')
		.order('nombre', { ascending: true })
		.returns<Planta[]>();

	return {
		perfil,
		plantas: plantas ?? [],
		error: error?.message ?? null
	};
};
