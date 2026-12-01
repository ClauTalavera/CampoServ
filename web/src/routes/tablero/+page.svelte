<script lang="ts">
	import { onMount } from 'svelte';
	import AppHeader from '#lib/components/AppHeader.svelte';
	import EstadoBadge from '#lib/components/EstadoBadge.svelte';
	import { MENSAJE_ALERTA_CLIMA } from '#lib/clima';
	import { formatFecha } from '#lib/format';
	import { ESTADOS_ORDEN, ETIQUETA_ESTADO, type EstadoOrden } from '#lib/types';
	import type { PageProps } from './$types';
	import type { OrdenTablero } from './+page.server';

	let { data }: PageProps = $props();

	/** Lista local: se actualiza por Realtime sin recargar la página ni hacer polling. */
	let ordenes = $state<OrdenTablero[]>(data.ordenes);
	let avisoRealtime = $state<string | null>(null);
	let estadoCanal = $state<'conectando' | 'en_vivo' | 'error'>('conectando');
	let refrescando = $state(false);
	/** Solo oculta en pantalla las SEED-* (datos semilla); no las borra. Por defecto visibles. */
	let ocultarEjemplo = $state(false);

	const ordenesVisibles = $derived(
		ocultarEjemplo ? ordenes.filter((o) => !o.folio.startsWith('SEED-')) : ordenes
	);

	$effect(() => {
		ordenes = data.ordenes;
	});

	onMount(() => {
		const channel = data.supabase
			.channel('tablero-ordenes-hu11')
			.on(
				'postgres_changes',
				{ event: '*', schema: 'public', table: 'ordenes' },
				() => {
					void refrescarDesdeSupabase('Actualizado en vivo');
				}
			)
			.subscribe((status) => {
				if (status === 'SUBSCRIBED') {
					estadoCanal = 'en_vivo';
				} else if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') {
					estadoCanal = 'error';
				}
			});

		return () => {
			void data.supabase.removeChannel(channel);
		};
	});

	async function refrescarDesdeSupabase(mensaje: string) {
		if (refrescando) return;
		refrescando = true;
		try {
			let query = data.supabase
				.from('ordenes')
				.select(
					`
					*,
					planta:plantas(id, nombre, cliente),
					tecnico:perfiles!tecnico_id(id, nombre)
				`
				)
				.order('fecha_programada', { ascending: false })
				.order('created_at', { ascending: false });

			if (data.filtro) {
				query = query.eq('estado', data.filtro);
			}

			const { data: filas, error } = await query;
			if (error) {
				estadoCanal = 'error';
				avisoRealtime = `Realtime OK, pero falló el refresco: ${error.message}`;
				return;
			}

			ordenes = (filas ?? []) as OrdenTablero[];
			avisoRealtime = mensaje;
			window.setTimeout(() => {
				avisoRealtime = null;
			}, 2500);
		} finally {
			refrescando = false;
		}
	}

	function hrefFiltro(estado: EstadoOrden | null) {
		if (!estado) return '/tablero';
		return `/tablero?estado=${estado}`;
	}
</script>

<main class="min-h-screen bg-[var(--sinsa-mist)]">
	<AppHeader nombre={data.perfil.nombre} titulo="Tablero de órdenes" />

	<section class="mx-auto max-w-6xl px-6 py-8">
		<div class="mb-6 flex flex-wrap items-end justify-between gap-4">
			<div>
				<div class="mb-2 h-1 w-16 rounded-full bg-[var(--sinsa-green)]"></div>
				<h2 class="text-lg font-semibold text-[var(--sinsa-navy)]">Órdenes de servicio</h2>
				<p class="text-sm text-[var(--sinsa-grey)]">
					{ordenesVisibles.length} orden{ordenesVisibles.length === 1 ? '' : 'es'}
					{#if data.filtro}
						· filtro: {ETIQUETA_ESTADO[data.filtro as EstadoOrden]}
					{/if}
					{#if ocultarEjemplo}
						· sin ejemplos SEED
					{/if}
				</p>
			</div>
			<div class="flex flex-wrap items-center gap-3">
				<span
					class="inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-semibold ring-1 ring-inset
						{estadoCanal === 'en_vivo'
						? 'bg-emerald-50 text-emerald-800 ring-emerald-300'
						: estadoCanal === 'error'
							? 'bg-red-50 text-red-800 ring-red-300'
							: 'bg-slate-100 text-slate-600 ring-slate-300'}"
					title="HU-11 · Supabase Realtime (WebSocket), sin recargas periódicas"
				>
					<span
						class="h-1.5 w-1.5 rounded-full
							{estadoCanal === 'en_vivo'
							? 'bg-emerald-500'
							: estadoCanal === 'error'
								? 'bg-red-500'
								: 'bg-slate-400'}"
					></span>
					{#if estadoCanal === 'en_vivo'}
						En vivo
					{:else if estadoCanal === 'error'}
						Sin Realtime
					{:else}
						Conectando…
					{/if}
				</span>
				<a
					href="/ordenes/nueva"
					class="rounded-lg bg-[var(--sinsa-navy)] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[var(--sinsa-navy-deep)]"
				>
					Nueva orden
				</a>
			</div>
		</div>

		{#if data.creada}
			<p class="mb-4 rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-sm text-emerald-800">
				Orden creada: <strong>{data.creada}</strong>
			</p>
		{/if}

		{#if data.alertaClima}
			<p class="mb-4 rounded-lg border border-amber-300 bg-amber-50 px-3 py-2 text-sm text-amber-950">
				<strong>HU-05 · Clima extremo.</strong>
				{MENSAJE_ALERTA_CLIMA}
			</p>
		{:else if data.climaNoDisponible && data.creada}
			<p class="mb-4 rounded-lg border border-slate-200 bg-slate-50 px-3 py-2 text-sm text-slate-700">
				Pronóstico no disponible para esa fecha; la orden se guardó igual.
			</p>
		{/if}

		{#if data.avisoFeriado}
			<p class="mb-4 rounded-lg border border-amber-300 bg-amber-50 px-3 py-2 text-sm text-amber-950">
				<strong>HU-17 · Feriado.</strong>
				{data.avisoFeriado}
			</p>
		{/if}

		{#if avisoRealtime}
			<p class="mb-4 rounded-lg border border-sky-200 bg-sky-50 px-3 py-2 text-sm text-sky-800">
				{avisoRealtime}
			</p>
		{/if}

		{#if data.error}
			<p class="mb-4 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{data.error}</p>
		{/if}

		{#if estadoCanal === 'error'}
			<p class="mb-4 rounded-lg bg-amber-50 px-3 py-2 text-sm text-amber-900">
				No hay suscripción Realtime. En Supabase activa Realtime para la tabla
				<code class="font-mono">ordenes</code> (ver instrucciones abajo) o corre
				<code class="font-mono">supabase/enable_realtime_ordenes.sql</code>.
			</p>
		{/if}

		<div class="mb-4 flex flex-wrap items-center gap-3">
			<div class="flex flex-wrap gap-2">
				<a
					href={hrefFiltro(null)}
					class="rounded-full px-3 py-1 text-xs font-semibold ring-1 ring-inset
						{!data.filtro
						? 'bg-[var(--sinsa-navy)] text-white ring-[var(--sinsa-navy)]'
						: 'bg-white text-[var(--sinsa-navy)] ring-slate-300 hover:bg-slate-50'}"
				>
					Todas
				</a>
				{#each ESTADOS_ORDEN as estado}
					<a
						href={hrefFiltro(estado)}
						class="rounded-full px-3 py-1 text-xs font-semibold ring-1 ring-inset
							{data.filtro === estado
							? 'bg-[var(--sinsa-navy)] text-white ring-[var(--sinsa-navy)]'
							: 'bg-white text-[var(--sinsa-navy)] ring-slate-300 hover:bg-slate-50'}"
					>
						{ETIQUETA_ESTADO[estado]}
					</a>
				{/each}
			</div>
			<label
				class="inline-flex cursor-pointer items-center gap-2 rounded-lg bg-white px-3 py-1.5 text-sm font-medium text-[var(--sinsa-navy)] ring-1 ring-slate-300"
			>
				<input type="checkbox" class="size-4 accent-[var(--sinsa-navy)]" bind:checked={ocultarEjemplo} />
				Ocultar órdenes de ejemplo
			</label>
		</div>

		{#if ordenesVisibles.length === 0}
			<div class="rounded-2xl bg-white p-8 text-[var(--sinsa-grey)] shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				{#if ocultarEjemplo && ordenes.length > 0}
					No hay órdenes fuera de las de ejemplo{data.filtro ? ' con este estado' : ''}.
					Desmarca «Ocultar órdenes de ejemplo» para ver las SEED.
				{:else}
					No hay órdenes{data.filtro ? ' con este estado' : ''}. Crea una o corre el seed de demo.
				{/if}
			</div>
		{:else}
			<div class="overflow-x-auto rounded-2xl bg-white shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<table class="min-w-full text-left text-sm">
					<thead class="bg-[var(--sinsa-navy)] text-white">
						<tr>
							<th class="px-4 py-3 font-semibold">Folio</th>
							<th class="px-4 py-3 font-semibold">Planta</th>
							<th class="px-4 py-3 font-semibold">Técnico</th>
							<th class="px-4 py-3 font-semibold">Fecha</th>
							<th class="px-4 py-3 font-semibold">Estado</th>
							<th class="px-4 py-3 font-semibold"></th>
						</tr>
					</thead>
					<tbody>
						{#each ordenesVisibles as orden (orden.id)}
							<tr class="border-t border-slate-100 hover:bg-slate-50/80">
								<td class="px-4 py-3 font-medium text-[var(--sinsa-navy)]">{orden.folio}</td>
								<td class="px-4 py-3 text-[var(--sinsa-grey)]">
									{orden.planta?.nombre ?? '—'}
								</td>
								<td class="px-4 py-3 text-[var(--sinsa-grey)]">
									{orden.tecnico?.nombre ?? '—'}
								</td>
								<td class="px-4 py-3 text-[var(--sinsa-grey)]">
									{formatFecha(orden.fecha_programada)}
								</td>
								<td class="px-4 py-3">
									<EstadoBadge estado={orden.estado} />
								</td>
								<td class="px-4 py-3 text-right">
									<a
										href={`/ordenes/${orden.id}`}
										class="font-semibold text-[var(--sinsa-navy)] underline decoration-[var(--sinsa-green)] underline-offset-2"
									>
										Ver
									</a>
								</td>
							</tr>
						{/each}
					</tbody>
				</table>
			</div>
		{/if}
	</section>
</main>
