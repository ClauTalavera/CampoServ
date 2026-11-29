import { createClient } from '@supabase/supabase-js';
import { fail, redirect } from '@sveltejs/kit';
import { SUPABASE_ANON_KEY, SUPABASE_URL } from '$app/env/public';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ parent, url }) => {
	const { session, perfil } = await parent();
	const aviso = url.searchParams.get('aviso');

	if (session && perfil?.rol === 'COORDINADOR') {
		redirect(303, '/tablero');
	}

	return { aviso };
};

export const actions: Actions = {
	login: async ({ request, locals: { supabase } }) => {
		const form = await request.formData();
		const correo = String(form.get('correo') ?? '').trim().toLowerCase();
		const password = String(form.get('password') ?? '');

		if (!correo || !password) {
			return fail(400, { correo, error: 'Escribe correo y contraseña.' });
		}

		const { data, error } = await supabase.auth.signInWithPassword({
			email: correo,
			password
		});

		if (error || !data.user || !data.session) {
			const detalle = error?.message ?? 'sin detalle';
			const codigo = error?.code ?? 'desconocido';
			return fail(400, {
				correo,
				error: `No se pudo iniciar sesión (${codigo}): ${detalle}`
			});
		}

		// Cliente con el JWT explícito (evita consultas como "anon" sin permiso)
		const authed = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
			global: {
				headers: {
					Authorization: `Bearer ${data.session.access_token}`
				}
			},
			auth: {
				persistSession: false,
				autoRefreshToken: false
			}
		});

		// 1) Intento por RPC security definer
		const { data: perfilRpc, error: rpcError } = await authed.rpc('get_mi_perfil');
		let rol: string | null = null;

		if (!rpcError && Array.isArray(perfilRpc) && perfilRpc.length > 0) {
			rol = perfilRpc[0].rol;
		} else {
			// 2) Respaldo: select directo
			const { data: perfil, error: perfilError } = await authed
				.from('perfiles')
				.select('rol')
				.eq('id', data.user.id)
				.maybeSingle();

			if (perfilError) {
				return fail(400, {
					correo,
					error: `Error al leer perfil: ${perfilError.message}. Ejecuta supabase/grants.sql en el SQL Editor.`
				});
			}

			rol = perfil?.rol ?? null;
		}

		if (!rol) {
			return fail(400, {
				correo,
				error: `Tu cuenta no tiene perfil (id: ${data.user.id}). Ejecuta seed_perfiles.sql y grants.sql.`
			});
		}

		if (rol !== 'COORDINADOR') {
			await supabase.auth.signOut();
			return fail(403, {
				correo,
				error: 'Este panel es solo para coordinadores. Los técnicos usan la app Android.'
			});
		}

		// Deja la sesión en cookies del cliente SSR
		await supabase.auth.setSession({
			access_token: data.session.access_token,
			refresh_token: data.session.refresh_token
		});

		redirect(303, '/tablero');
	}
};
