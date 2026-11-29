import { redirect } from '@sveltejs/kit';
import type { Perfil } from '#lib/types';

export function requireCoordinador(session: unknown, perfil: Perfil | null) {
	if (!session || !perfil) {
		redirect(303, '/login');
	}
	if (perfil.rol !== 'COORDINADOR') {
		redirect(303, '/login?aviso=tecnico');
	}
	return perfil;
}
