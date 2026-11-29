import { redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ parent }) => {
	const { session, perfil } = await parent();

	if (!session || !perfil) {
		redirect(303, '/login');
	}

	if (perfil.rol === 'COORDINADOR') {
		redirect(303, '/tablero');
	}

	// El técnico usa la app Android; en web solo mostramos aviso
	redirect(303, '/login?aviso=tecnico');
};
