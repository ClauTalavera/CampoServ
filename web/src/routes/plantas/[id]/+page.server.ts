import { error, fail, redirect } from '@sveltejs/kit';
import { requireCoordinador } from '#lib/server/guard';
import { geocodeAddress } from '#lib/server/nominatim';
import type { Planta } from '#lib/types';
import type { Actions, PageServerLoad } from './$types';

const MSG_NO_ENCONTRADA =
	'No encontramos la dirección. Haz clic en el mapa para marcar la ubicación.';

export const load: PageServerLoad = async ({ parent, params, locals: { supabase }, url }) => {
	const { session, perfil } = await parent();
	requireCoordinador(session, perfil);

	const { data: planta, error: qError } = await supabase
		.from('plantas')
		.select('*')
		.eq('id', params.id)
		.maybeSingle<Planta>();

	if (qError || !planta) {
		error(404, 'Planta no encontrada');
	}

	return {
		perfil,
		planta,
		guardado: url.searchParams.get('guardado') === '1'
	};
};

export const actions: Actions = {
	ubicar: async ({ request, params, locals: { supabase, safeGetSession } }) => {
		const { session, perfil } = await safeGetSession();
		requireCoordinador(session, perfil);

		const form = await request.formData();
		const values = readForm(form);
		await getPlanta(supabase, params.id);

		if (!values.direccion) {
			return fail(400, {
				nombre: values.nombre,
				cliente: values.cliente,
				correo_contacto: values.correo_contacto,
				direccion: values.direccion,
				candidatos: [],
				error: 'Escribe una dirección para ubicar.'
			});
		}

		try {
			const candidatos = await geocodeAddress(values.direccion);
			if (!candidatos.length) {
				return fail(400, {
					nombre: values.nombre,
					cliente: values.cliente,
					correo_contacto: values.correo_contacto,
					direccion: values.direccion,
					candidatos: [],
					error: `${MSG_NO_ENCONTRADA} (buscamos: “${values.direccion}”)`
				});
			}

			// No devolvemos latitud/longitud aquí: el cliente conserva las del marcador
			// hasta que el usuario elija un resultado o mueva el mapa.
			return {
				nombre: values.nombre,
				cliente: values.cliente,
				correo_contacto: values.correo_contacto,
				direccion: values.direccion,
				candidatos,
				aviso: `Encontramos ${candidatos.length} resultado(s) cercanos. El número exacto a veces no está en el mapa: elige el más parecido y arrastra el marcador al punto preciso.`
			};
		} catch {
			return fail(400, {
				nombre: values.nombre,
				cliente: values.cliente,
				correo_contacto: values.correo_contacto,
				direccion: values.direccion,
				candidatos: [],
				error: MSG_NO_ENCONTRADA
			});
		}
	},

	guardar: async ({ request, params, locals: { supabase, safeGetSession } }) => {
		const { session, perfil } = await safeGetSession();
		requireCoordinador(session, perfil);

		const form = await request.formData();
		const values = readForm(form);
		const latitud = Number(values.latitud);
		const longitud = Number(values.longitud);

		if (!values.nombre || !values.cliente || !values.correo_contacto || !values.direccion) {
			return fail(400, {
				...values,
				candidatos: [],
				error: 'Completa nombre, cliente, correo y dirección.'
			});
		}
		if (Number.isNaN(latitud) || Number.isNaN(longitud)) {
			return fail(400, {
				...values,
				candidatos: [],
				error: 'Faltan coordenadas válidas. Mueve el marcador o elige un resultado.'
			});
		}

		const { data: actualizada, error: uError } = await supabase
			.from('plantas')
			.update({
				nombre: values.nombre,
				cliente: values.cliente,
				correo_contacto: values.correo_contacto,
				direccion: values.direccion,
				latitud,
				longitud,
				geocerca_metros: 150
			})
			.eq('id', params.id)
			.select('id, latitud, longitud')
			.maybeSingle();

		if (uError) {
			return fail(400, {
				...values,
				candidatos: [],
				error: `No se pudo guardar: ${uError.message}`
			});
		}

		if (!actualizada) {
			return fail(400, {
				...values,
				candidatos: [],
				error: 'No se actualizó ninguna planta. Revisa permisos o recarga la página.'
			});
		}

		redirect(303, `/plantas/${params.id}?guardado=1`);
	}
};

function readForm(form: FormData) {
	return {
		nombre: String(form.get('nombre') ?? '').trim(),
		cliente: String(form.get('cliente') ?? '').trim(),
		correo_contacto: String(form.get('correo_contacto') ?? '').trim(),
		direccion: String(form.get('direccion') ?? '').trim(),
		latitud: String(form.get('latitud') ?? '').trim(),
		longitud: String(form.get('longitud') ?? '').trim()
	};
}

async function getPlanta(supabase: App.Locals['supabase'], id: string) {
	const { data, error: qError } = await supabase.from('plantas').select('id').eq('id', id).single();
	if (qError || !data) error(404, 'Planta no encontrada');
	return data;
}
