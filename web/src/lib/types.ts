export type RolUsuario = 'COORDINADOR' | 'TECNICO';

export type Perfil = {
	id: string;
	nombre: string;
	correo: string;
	rol: RolUsuario;
	created_at: string;
};

export type Planta = {
	id: string;
	nombre: string;
	cliente: string;
	correo_contacto: string;
	direccion: string;
	latitud: number;
	longitud: number;
	geocerca_metros: number;
	created_at: string;
	updated_at: string;
};

/** PDF §7: ASIGNADA → EN_SITIO → COMPLETADA (+ CANCELADA solo desde ASIGNADA, HU-18) */
export type EstadoOrden = 'ASIGNADA' | 'EN_SITIO' | 'COMPLETADA' | 'CANCELADA';

export const ESTADOS_ORDEN: EstadoOrden[] = [
	'ASIGNADA',
	'EN_SITIO',
	'COMPLETADA',
	'CANCELADA'
];

export const ETIQUETA_ESTADO: Record<EstadoOrden, string> = {
	ASIGNADA: 'Asignada',
	EN_SITIO: 'En sitio',
	COMPLETADA: 'Completada',
	CANCELADA: 'Cancelada'
};

export type Orden = {
	id: string;
	folio: string;
	planta_id: string;
	tecnico_id: string;
	descripcion: string;
	fecha_programada: string;
	estado: EstadoOrden;
	temp_max_c: number | null;
	temp_min_c: number | null;
	probabilidad_lluvia: number | null;
	pronostico_disponible: boolean;
	hora_llegada: string | null;
	lat_llegada: number | null;
	lng_llegada: number | null;
	hora_cierre: string | null;
	notas: string | null;
	reporte_enviado_at: string | null;
	motivo_cancelacion: string | null;
	created_at: string;
	updated_at: string;
};
