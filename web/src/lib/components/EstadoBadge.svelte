<script lang="ts">
	import { ETIQUETA_ESTADO, type EstadoOrden } from '#lib/types';

	type Props = { estado: EstadoOrden };

	let { estado }: Props = $props();

	/** PDF HU-06: ASIGNADA azul, EN_SITIO naranja, COMPLETADA verde; CANCELADA gris */
	const clases: Record<EstadoOrden, string> = {
		ASIGNADA: 'bg-blue-100 text-blue-800 ring-blue-300',
		EN_SITIO: 'bg-orange-100 text-orange-800 ring-orange-300',
		COMPLETADA: 'bg-emerald-100 text-emerald-800 ring-emerald-300',
		CANCELADA: 'bg-slate-200 text-slate-700 ring-slate-400'
	};
</script>

<span
	class="inline-flex rounded-full px-2.5 py-0.5 text-xs font-semibold ring-1 ring-inset {clases[estado]}"
>
	{ETIQUETA_ESTADO[estado]}
</span>
