/** Fecha YYYY-MM-DD → dd/mm/aaaa (zona Chihuahua) */
export function formatFecha(isoDate: string | null | undefined): string {
	if (!isoDate) return '—';
	const d = new Date(`${isoDate}T12:00:00`);
	if (Number.isNaN(d.getTime())) return isoDate;
	return d.toLocaleDateString('es-MX', {
		day: '2-digit',
		month: '2-digit',
		year: 'numeric',
		timeZone: 'America/Chihuahua'
	});
}

/** timestamptz → dd/mm/aaaa HH:mm */
export function formatFechaHora(iso: string | null | undefined): string {
	if (!iso) return '—';
	const d = new Date(iso);
	if (Number.isNaN(d.getTime())) return iso;
	return d.toLocaleString('es-MX', {
		day: '2-digit',
		month: '2-digit',
		year: 'numeric',
		hour: '2-digit',
		minute: '2-digit',
		hour12: false,
		timeZone: 'America/Chihuahua'
	});
}
