import { createServerClient } from '@supabase/ssr';
import { type Handle } from '@sveltejs/kit';
import { SUPABASE_ANON_KEY, SUPABASE_URL } from '$app/env/public';
import type { Perfil } from '#lib/types';

export const handle: Handle = async ({ event, resolve }) => {
	event.locals.supabase = createServerClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
		cookies: {
			getAll: () => event.cookies.getAll(),
			setAll: (cookiesToSet) => {
				cookiesToSet.forEach(({ name, value, options }) => {
					event.cookies.set(name, value, { ...options, path: '/' });
				});
			}
		}
	});

	event.locals.safeGetSession = async () => {
		const {
			data: { user },
			error
		} = await event.locals.supabase.auth.getUser();

		if (error || !user) {
			return { session: null, user: null, perfil: null };
		}

		const {
			data: { session }
		} = await event.locals.supabase.auth.getSession();

		const { data: perfilRpc } = await event.locals.supabase.rpc('get_mi_perfil');
		let perfil: Perfil | null = null;

		if (Array.isArray(perfilRpc) && perfilRpc[0]) {
			const row = perfilRpc[0];
			perfil = {
				id: row.id,
				nombre: row.nombre,
				correo: row.correo,
				rol: row.rol,
				created_at: ''
			};
		} else {
			const { data } = await event.locals.supabase
				.from('perfiles')
				.select('id, nombre, correo, rol, created_at')
				.eq('id', user.id)
				.maybeSingle<Perfil>();
			perfil = data ?? null;
		}

		return { session, user, perfil };
	};

	return resolve(event, {
		filterSerializedResponseHeaders(name) {
			return name === 'content-range' || name === 'x-supabase-api-version';
		}
	});
};
