/** HU-05: alerta si máx > 38 °C o mín < 0 °C */
export function esTemperaturaExtrema(
	tempMaxC: number | null | undefined,
	tempMinC: number | null | undefined
): boolean {
	return (tempMaxC != null && tempMaxC > 38) || (tempMinC != null && tempMinC < 0);
}

export const MENSAJE_ALERTA_CLIMA =
	'Alerta: temperatura extrema (máxima > 38 °C o mínima < 0 °C). El técnico debe ir prevenido.';
