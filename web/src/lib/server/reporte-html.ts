import { formatFechaHora } from '#lib/format';

export type ReporteDatos = {
	folio: string;
	plantaNombre: string;
	plantaDireccion: string;
	tecnicoNombre: string;
	horaLlegada: string | null;
	horaCierre: string | null;
	notas: string | null;
	fotos: { etiqueta: string; url: string }[];
};

export function buildReporteHtml(d: ReporteDatos): string {
	const notas = escapeHtml(d.notas?.trim() || 'Sin notas.');
	const fotosHtml =
		d.fotos.length === 0
			? '<p style="color:#58595b">No hay fotos de evidencia en esta orden.</p>'
			: `<ul style="padding-left:18px">${d.fotos
					.map(
						(f) =>
							`<li style="margin:8px 0"><strong>${escapeHtml(f.etiqueta)}:</strong> <a href="${escapeAttr(f.url)}">Ver foto</a></li>`
					)
					.join('')}</ul>`;

	return `<!DOCTYPE html>
<html lang="es">
<body style="margin:0;font-family:Segoe UI,Arial,sans-serif;background:#eef3f8;color:#002d5a">
  <div style="max-width:640px;margin:24px auto;background:#fff;border-radius:12px;overflow:hidden;border:1px solid #d7e0ea">
    <div style="background:#002d5a;padding:20px 24px;border-bottom:4px solid #8cc63f">
      <p style="margin:0;color:#8cc63f;font-size:12px;letter-spacing:0.12em;text-transform:uppercase;font-weight:700">CampoServ · SINSA</p>
      <h1 style="margin:8px 0 0;color:#fff;font-size:22px">Reporte de servicio</h1>
    </div>
    <div style="padding:24px">
      <p style="margin:0 0 16px;color:#58595b">Estimado contacto,</p>
      <p style="margin:0 0 20px;color:#58595b">Adjuntamos el resumen del servicio técnico realizado.</p>
      <table style="width:100%;border-collapse:collapse;font-size:14px">
        <tr><td style="padding:8px 0;color:#58595b;width:40%">Folio</td><td style="padding:8px 0;font-weight:700">${escapeHtml(d.folio)}</td></tr>
        <tr><td style="padding:8px 0;color:#58595b">Planta</td><td style="padding:8px 0;font-weight:600">${escapeHtml(d.plantaNombre)}</td></tr>
        <tr><td style="padding:8px 0;color:#58595b">Dirección</td><td style="padding:8px 0">${escapeHtml(d.plantaDireccion)}</td></tr>
        <tr><td style="padding:8px 0;color:#58595b">Técnico</td><td style="padding:8px 0">${escapeHtml(d.tecnicoNombre)}</td></tr>
        <tr><td style="padding:8px 0;color:#58595b">Hora de llegada</td><td style="padding:8px 0">${escapeHtml(formatFechaHora(d.horaLlegada))}</td></tr>
        <tr><td style="padding:8px 0;color:#58595b">Hora de cierre</td><td style="padding:8px 0">${escapeHtml(formatFechaHora(d.horaCierre))}</td></tr>
      </table>
      <h2 style="margin:24px 0 8px;font-size:16px;color:#002d5a">Notas del servicio</h2>
      <p style="margin:0;white-space:pre-wrap;color:#58595b">${notas}</p>
      <h2 style="margin:24px 0 8px;font-size:16px;color:#002d5a">Evidencias (fotos)</h2>
      ${fotosHtml}
      <p style="margin:28px 0 0;font-size:12px;color:#8a8b8d">Los enlaces de las fotos caducan en unos días. Si necesita reenvío, contacte a SINSA.</p>
    </div>
  </div>
</body>
</html>`;
}

function escapeHtml(s: string) {
	return s
		.replaceAll('&', '&amp;')
		.replaceAll('<', '&lt;')
		.replaceAll('>', '&gt;')
		.replaceAll('"', '&quot;');
}

function escapeAttr(s: string) {
	return escapeHtml(s).replaceAll("'", '&#39;');
}
