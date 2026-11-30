import { fail, redirect } from '@sveltejs/kit';
import { requireCoordinador } from '#lib/server/guard';
import { avisoSiFeriado, mapaFeriadosMexico } from '#lib/server/feriados';
import { fetchPronostico } from '#lib/server/openmeteo';
import type { Perfil, Planta } from '#lib/types';
import type { Actions, PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ parent, locals: { supabase } }) => {
	const { session, perfil } = await parent();
	requireCoordinador(session, perfil);

	const anioActual = new Date().getFullYear();

	const [{ data: plantas }, { data: tecnicos }, feriados] = await Promise.all([
		supabase.from('plantas').select('id, nombre, cliente, latitud, longitud').order('nombre'),
		supabase
			.from('perfiles')
			.select('id, nombre, correo, rol')
			.eq('rol', 'TECNICO')
			.order('nombre'),
		// HU-17: precarga año actual y siguiente (cache en servidor).
		mapaFeriadosMexico([anioActual, anioActual + 1])
	]);

	return {
		perfil,
		plantas: (plantas ?? []) as Pick<Planta, 'id' | 'nombre' | 'cliente' | 'latitud' | 'longitud'>[],
		tecnicos: (tecnicos ?? []) as Pick<Perfil, 'id' | 'nombre' | 'correo' | 'rol'>[],
		feriadosPorFecha: feriados.porFecha,
		feriadosAnios: feriados.aniosDisponibles
	};
};

export const actions: Actions = {
	crear: async ({ request, locals: { supabase, safeGetSession } }) => {
		const { session, perfil } = await safeGetSession();
		requireCoordinador(session, perfil);

		const form = await request.formData();
		const planta_id = String(form.get('planta_id') ?? '').trim();
		const tecnico_id = String(form.get('tecnico_id') ?? '').trim();
		const fecha_programada = String(form.get('fecha_programada') ?? '').trim();
		const descripcion = String(form.get('descripcion') ?? '').trim();

		const values = { planta_id, tecnico_id, fecha_programada, descripcion };

		if (!planta_id || !tecnico_id || !fecha_programada || !descripcion) {
			return fail(400, {
				...values,
				error: 'Completa planta, técnico, fecha y descripción.'
			});
		}

		const { data: planta, error: plantaError } = await supabase
			.from('plantas')
			.select('id, latitud, longitud')
			.eq('id', planta_id)
			.maybeSingle();

		if (plantaError || !planta) {
			return fail(400, { ...values, error: 'La planta seleccionada no existe.' });
		}

		const { data: tecnico, error: tecnicoError } = await supabase
			.from('perfiles')
			.select('id, rol')
			.eq('id', tecnico_id)
			.eq('rol', 'TECNICO')
			.maybeSingle();

		if (tecnicoError || !tecnico) {
			return fail(400, { ...values, error: 'El técnico seleccionado no es válido.' });
		}

		// Clima y feriados en paralelo; si fallan, la orden se guarda igual.
		const [pronostico, avisoFeriado] = await Promise.all([
			fetchPronostico(planta.latitud, planta.longitud, fecha_programada),
			avisoSiFeriado(fecha_programada)
		]);

		const { data: orden, error } = await supabase
			.from('ordenes')
			.insert({
				planta_id,
				tecnico_id,
				descripcion,
				fecha_programada,
				estado: 'ASIGNADA',
				temp_max_c: pronostico.tempMaxC,
				temp_min_c: pronostico.tempMinC,
				probabilidad_lluvia: pronostico.probabilidadLluvia,
				pronostico_disponible: pronostico.disponible
			})
			.select('id, folio')
			.single();

		if (error || !orden) {
			return fail(400, {
				...values,
				error: `No se pudo crear la orden: ${error?.message ?? 'error desconocido'}`
			});
		}

		const qs = new URLSearchParams({ creada: orden.folio });
		if (pronostico.alertaExtremo) {
			qs.set('alerta_clima', '1');
		}
		if (!pronostico.disponible) {
			qs.set('clima', 'na');
		}
		if (avisoFeriado) {
			qs.set('aviso_feriado', avisoFeriado);
		}
		redirect(303, `/tablero?${qs.toString()}`);
	}
};
