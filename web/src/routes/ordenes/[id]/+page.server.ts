import { error, fail, redirect } from '@sveltejs/kit';
import { requireCoordinador } from '#lib/server/guard';
import { sendTransactionalEmail } from '#lib/server/brevo';
import { buildReporteHtml } from '#lib/server/reporte-html';
import type { EstadoOrden, Orden, Perfil, Planta } from '#lib/types';
import type { Actions, PageServerLoad } from './$types';

export type EvidenciaRow = {
	id: string;
	etiqueta: 'ANTES' | 'DESPUES';
	storage_path: string;
	created_at: string;
	url: string | null;
};

export type OrdenDetalle = Orden & {
	planta: Planta | null;
	tecnico: Pick<Perfil, 'id' | 'nombre' | 'correo'> | null;
};

const FOTO_LINK_TTL_SEC = 60 * 60 * 24 * 7; // 7 días para el correo

export const load: PageServerLoad = async ({ parent, params, locals: { supabase } }) => {
	const { session, perfil } = await parent();
	requireCoordinador(session, perfil);

	const { data: orden, error: qError } = await supabase
		.from('ordenes')
		.select(
			`
			*,
			planta:plantas(*),
			tecnico:perfiles!tecnico_id(id, nombre, correo)
		`
		)
		.eq('id', params.id)
		.maybeSingle();

	if (qError || !orden) {
		error(404, 'Orden no encontrada');
	}

	const { data: evidenciasRaw } = await supabase
		.from('evidencias')
		.select('id, etiqueta, storage_path, created_at')
		.eq('orden_id', params.id)
		.order('etiqueta');

	const evidencias: EvidenciaRow[] = [];
	for (const ev of evidenciasRaw ?? []) {
		const { data: signed } = await supabase.storage
			.from('evidencias')
			.createSignedUrl(ev.storage_path, 3600);
		evidencias.push({
			...ev,
			url: signed?.signedUrl ?? null
		});
	}

	return {
		perfil,
		orden: orden as OrdenDetalle,
		evidencias
	};
};

export const actions: Actions = {
	cancelar: async ({ request, params, locals: { supabase, safeGetSession } }) => {
		const { session, perfil } = await safeGetSession();
		requireCoordinador(session, perfil);

		const form = await request.formData();
		const motivo = String(form.get('motivo') ?? '').trim();

		if (motivo.length < 5) {
			return fail(400, { error: 'Escribe un motivo de cancelación (mínimo 5 caracteres).' });
		}

		const { data: actual, error: getError } = await supabase
			.from('ordenes')
			.select('id, estado')
			.eq('id', params.id)
			.maybeSingle();

		if (getError || !actual) {
			return fail(404, { error: 'Orden no encontrada.' });
		}

		// HU-18: CANCELADA solo desde ASIGNADA
		if ((actual.estado as EstadoOrden) !== 'ASIGNADA') {
			return fail(400, {
				error: 'Solo se pueden cancelar órdenes en estado Asignada (HU-18).'
			});
		}

		const { error: uError } = await supabase
			.from('ordenes')
			.update({
				estado: 'CANCELADA',
				motivo_cancelacion: motivo
			})
			.eq('id', params.id);

		if (uError) {
			return fail(500, { error: `No se pudo cancelar: ${uError.message}` });
		}

		redirect(303, `/ordenes/${params.id}?cancelada=1`);
	},

	enviar_reporte: async ({ params, locals: { supabase, safeGetSession } }) => {
		const { session, perfil } = await safeGetSession();
		requireCoordinador(session, perfil);

		const { data: orden, error: qError } = await supabase
			.from('ordenes')
			.select(
				`
				*,
				planta:plantas(*),
				tecnico:perfiles!tecnico_id(id, nombre, correo)
			`
			)
			.eq('id', params.id)
			.maybeSingle();

		if (qError || !orden) {
			return fail(404, { reporteError: 'Orden no encontrada.' });
		}

		const detalle = orden as OrdenDetalle;

		if (detalle.estado !== 'COMPLETADA') {
			return fail(400, {
				reporteError: 'Solo se puede enviar el reporte de una orden Completada (HU-10).'
			});
		}

		const planta = detalle.planta;
		if (!planta?.correo_contacto) {
			return fail(400, {
				reporteError: 'La planta no tiene correo de contacto.'
			});
		}

		const { data: evidenciasRaw } = await supabase
			.from('evidencias')
			.select('etiqueta, storage_path')
			.eq('orden_id', params.id)
			.order('etiqueta');

		const fotos: { etiqueta: string; url: string }[] = [];
		for (const ev of evidenciasRaw ?? []) {
			const { data: signed } = await supabase.storage
				.from('evidencias')
				.createSignedUrl(ev.storage_path, FOTO_LINK_TTL_SEC);
			if (signed?.signedUrl) {
				fotos.push({
					etiqueta: ev.etiqueta === 'ANTES' ? 'Antes' : 'Después',
					url: signed.signedUrl
				});
			}
		}

		const html = buildReporteHtml({
			folio: detalle.folio,
			plantaNombre: planta.nombre,
			plantaDireccion: planta.direccion,
			tecnicoNombre: detalle.tecnico?.nombre ?? '—',
			horaLlegada: detalle.hora_llegada,
			horaCierre: detalle.hora_cierre,
			notas: detalle.notas,
			fotos
		});

		const envio = await sendTransactionalEmail({
			toEmail: planta.correo_contacto,
			toName: planta.cliente,
			subject: `Reporte de servicio ${detalle.folio} — ${planta.nombre}`,
			html
		});

		if (!envio.ok) {
			return fail(502, { reporteError: envio.error });
		}

		const enviadoAt = new Date().toISOString();
		const { error: uError } = await supabase
			.from('ordenes')
			.update({ reporte_enviado_at: enviadoAt })
			.eq('id', params.id);

		if (uError) {
			return fail(500, {
				reporteError: `El correo se envió, pero no se pudo guardar la fecha: ${uError.message}. Revisa y reintenta si hace falta.`
			});
		}

		redirect(303, `/ordenes/${params.id}?reporte=1`);
	}
};
