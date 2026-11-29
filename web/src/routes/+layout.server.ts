import type { LayoutServerLoad } from './$types';

export const load: LayoutServerLoad = async ({ locals: { safeGetSession }, cookies }) => {
	const { session, user, perfil } = await safeGetSession();
	return {
		session,
		user,
		perfil,
		cookies: cookies.getAll()
	};
};
