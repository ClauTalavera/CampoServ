import { fail, redirect } from '@sveltejs/kit';
import { requireCoordinador } from '#lib/server/guard';
import { geocodeAddress } from '#lib/server/nominatim';
import type { Actions, PageServerLoad } from './$types';

const MSG_NO_ENCONTRADA =
	'No encontramos la dirección. Haz clic en el mapa para marcar la ubicación.';

export const load: PageServerLoad = async ({ parent }) => {
	const { session, perfil } = await parent();
	requireCoordinador(session, perfil);
	return { perfil };
};

export const actions: Actions = {
	ubicar: async ({ request }) => {
		const form = await request.formData();
		const values = readForm(form);
		const direccion = values.direccion;

		if (!direccion) {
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
			const candidatos = await geocodeAddress(direccion);
			if (!candidatos.length) {
				return fail(400, {
					nombre: values.nombre,
					cliente: values.cliente,
					correo_contacto: values.correo_contacto,
					direccion: values.direccion,
					candidatos: [],
					error: `${MSG_NO_ENCONTRADA} (buscamos: “${direccion}”)`
				});
			}

			// No devolver lat/lng: el marcador del cliente manda hasta que elijan un resultado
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
				...values,
				candidatos: [],
				error: MSG_NO_ENCONTRADA
			});
		}
	},

	guardar: async ({ request, locals: { supabase, safeGetSession } }) => {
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
				error: 'Faltan coordenadas. Usa Ubicar, elige un resultado o haz clic en el mapa.'
			});
		}

		const { error } = await supabase.from('plantas').insert({
			nombre: values.nombre,
			cliente: values.cliente,
			correo_contacto: values.correo_contacto,
			direccion: values.direccion,
			latitud,
			longitud,
			geocerca_metros: 150
		});

		if (error) {
			return fail(400, {
				...values,
				candidatos: [],
				error: `No se pudo guardar: ${error.message}`
			});
		}

		redirect(303, '/plantas');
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
