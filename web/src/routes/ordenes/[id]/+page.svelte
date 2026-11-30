<script lang="ts">
	import { enhance } from '$app/forms';
	import { page } from '$app/state';
	import AppHeader from '#lib/components/AppHeader.svelte';
	import EstadoBadge from '#lib/components/EstadoBadge.svelte';
	import { esTemperaturaExtrema, MENSAJE_ALERTA_CLIMA } from '#lib/clima';
	import { formatFecha, formatFechaHora } from '#lib/format';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const orden = $derived(data.orden);
	const planta = $derived(orden.planta);
	const tecnico = $derived(orden.tecnico);
	const cancelable = $derived(orden.estado === 'ASIGNADA');
	const canceladaOk = $derived(page.url.searchParams.get('cancelada') === '1');
	const reporteOk = $derived(page.url.searchParams.get('reporte') === '1');
	const alertaClima = $derived(
		orden.pronostico_disponible && esTemperaturaExtrema(orden.temp_max_c, orden.temp_min_c)
	);
	let enviandoReporte = $state(false);
</script>

<main class="min-h-screen bg-[var(--sinsa-mist)]">
	<AppHeader nombre={data.perfil.nombre} titulo="Detalle de orden" />

	<section class="mx-auto max-w-4xl space-y-6 px-6 py-8">
		<div class="flex flex-wrap items-start justify-between gap-3">
			<div>
				<a
					href="/tablero"
					class="text-sm font-semibold text-[var(--sinsa-navy)] underline decoration-[var(--sinsa-green)] underline-offset-2"
				>
					← Volver al tablero
				</a>
				<div class="mt-3 mb-2 h-1 w-16 rounded-full bg-[var(--sinsa-green)]"></div>
				<div class="flex flex-wrap items-center gap-3">
					<h2 class="text-2xl font-bold text-[var(--sinsa-navy)]">{orden.folio}</h2>
					<EstadoBadge estado={orden.estado} />
				</div>
				<p class="mt-1 text-sm text-[var(--sinsa-grey)]">
					Programada: {formatFecha(orden.fecha_programada)}
				</p>
			</div>
		</div>

		{#if canceladaOk}
			<p class="rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-sm text-emerald-800">
				Orden cancelada.
			</p>
		{/if}

		{#if form?.error}
			<p class="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{form.error}</p>
		{/if}

		<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
			<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">Servicio</h3>
			<p class="mt-3 whitespace-pre-wrap text-[var(--sinsa-grey)]">{orden.descripcion}</p>
		</div>

		<div class="grid gap-6 md:grid-cols-2">
			<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">Planta</h3>
				{#if planta}
					<p class="mt-3 font-semibold text-[var(--sinsa-navy)]">{planta.nombre}</p>
					<p class="text-sm text-[var(--sinsa-grey)]">Contacto: {planta.cliente}</p>
					<p class="text-sm text-[var(--sinsa-grey)]">{planta.correo_contacto}</p>
					<p class="mt-2 text-sm text-[var(--sinsa-grey)]">{planta.direccion}</p>
					<p class="mt-1 text-xs text-[var(--sinsa-grey)]">
						{planta.latitud.toFixed(5)}, {planta.longitud.toFixed(5)} · geocerca {planta.geocerca_metros} m
					</p>
				{:else}
					<p class="mt-3 text-sm text-[var(--sinsa-grey)]">Sin planta</p>
				{/if}
			</div>

			<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">Técnico</h3>
				{#if tecnico}
					<p class="mt-3 font-semibold text-[var(--sinsa-navy)]">{tecnico.nombre}</p>
					<p class="text-sm text-[var(--sinsa-grey)]">{tecnico.correo}</p>
				{:else}
					<p class="mt-3 text-sm text-[var(--sinsa-grey)]">Sin técnico</p>
				{/if}
			</div>
		</div>

		<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
			<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">
				Pronóstico del clima
			</h3>
			{#if orden.pronostico_disponible}
				{#if alertaClima}
					<p class="mt-3 rounded-lg border border-amber-300 bg-amber-50 px-3 py-2 text-sm text-amber-950">
						<strong>Alerta.</strong>
						{MENSAJE_ALERTA_CLIMA}
					</p>
				{/if}
				<dl class="mt-3 grid gap-3 sm:grid-cols-3">
					<div>
						<dt class="text-xs text-[var(--sinsa-grey)]">Máx.</dt>
						<dd
							class="text-lg font-semibold {orden.temp_max_c != null && orden.temp_max_c > 38
								? 'text-amber-700'
								: 'text-[var(--sinsa-navy)]'}"
						>
							{orden.temp_max_c ?? '—'} °C
						</dd>
					</div>
					<div>
						<dt class="text-xs text-[var(--sinsa-grey)]">Mín.</dt>
						<dd
							class="text-lg font-semibold {orden.temp_min_c != null && orden.temp_min_c < 0
								? 'text-sky-700'
								: 'text-[var(--sinsa-navy)]'}"
						>
							{orden.temp_min_c ?? '—'} °C
						</dd>
					</div>
					<div>
						<dt class="text-xs text-[var(--sinsa-grey)]">Prob. lluvia</dt>
						<dd class="text-lg font-semibold text-[var(--sinsa-navy)]">
							{orden.probabilidad_lluvia ?? '—'} %
						</dd>
					</div>
				</dl>
			{:else}
				<p class="mt-3 text-sm text-[var(--sinsa-grey)]">Pronóstico no disponible</p>
			{/if}
		</div>

		<div class="grid gap-6 md:grid-cols-2">
			<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">
					Check-in / cierre
				</h3>
				<dl class="mt-3 space-y-2 text-sm">
					<div class="flex justify-between gap-4">
						<dt class="text-[var(--sinsa-grey)]">Llegada</dt>
						<dd class="font-medium text-[var(--sinsa-navy)]">{formatFechaHora(orden.hora_llegada)}</dd>
					</div>
					{#if orden.lat_llegada != null && orden.lng_llegada != null}
						<div class="flex justify-between gap-4">
							<dt class="text-[var(--sinsa-grey)]">Coords llegada</dt>
							<dd class="font-mono text-xs text-[var(--sinsa-navy)]">
								{orden.lat_llegada.toFixed(5)}, {orden.lng_llegada.toFixed(5)}
							</dd>
						</div>
					{/if}
					<div class="flex justify-between gap-4">
						<dt class="text-[var(--sinsa-grey)]">Cierre</dt>
						<dd class="font-medium text-[var(--sinsa-navy)]">{formatFechaHora(orden.hora_cierre)}</dd>
					</div>
				</dl>
			</div>

			<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">Notas</h3>
				{#if orden.notas}
					<p class="mt-3 whitespace-pre-wrap text-sm text-[var(--sinsa-grey)]">{orden.notas}</p>
				{:else}
					<p class="mt-3 text-sm text-[var(--sinsa-grey)]">Sin notas aún.</p>
				{/if}
				{#if orden.motivo_cancelacion}
					<p class="mt-4 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-800">
						<strong>Motivo cancelación:</strong>
						{orden.motivo_cancelacion}
					</p>
				{/if}
			</div>
		</div>

		<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
			<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">
				Evidencias (fotos)
			</h3>
			{#if data.evidencias.length === 0}
				<p class="mt-3 text-sm text-[var(--sinsa-grey)]">
					Aún no hay fotos. El técnico las sube desde la app al cerrar el servicio.
				</p>
			{:else}
				<div class="mt-4 grid gap-4 sm:grid-cols-2">
					{#each data.evidencias as ev}
						<figure class="overflow-hidden rounded-xl ring-1 ring-slate-200">
							{#if ev.url}
								<img src={ev.url} alt={`Evidencia ${ev.etiqueta}`} class="h-48 w-full object-cover" />
							{:else}
								<div class="flex h-48 items-center justify-center bg-slate-100 text-sm text-slate-500">
									Sin vista previa
								</div>
							{/if}
							<figcaption class="px-3 py-2 text-sm font-semibold text-[var(--sinsa-navy)]">
								{ev.etiqueta === 'ANTES' ? 'Antes' : 'Después'}
							</figcaption>
						</figure>
					{/each}
				</div>
			{/if}
		</div>

		{#if orden.estado === 'COMPLETADA'}
			<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<h3 class="text-sm font-semibold tracking-wide text-[var(--sinsa-navy)] uppercase">
					Reporte al cliente
				</h3>
				<p class="mt-2 text-sm text-[var(--sinsa-grey)]">
					Se envía desde el servidor (Brevo) al correo de la planta:
					<strong class="text-[var(--sinsa-navy)]">{planta?.correo_contacto ?? '—'}</strong>
				</p>
				{#if reporteOk}
					<p class="mt-3 rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-sm text-emerald-800">
						Reporte enviado correctamente.
					</p>
				{/if}
				{#if orden.reporte_enviado_at}
					<p class="mt-2 text-sm text-emerald-700">
						Ya enviado: {formatFechaHora(orden.reporte_enviado_at)}
					</p>
				{/if}
				{#if form?.reporteError}
					<p class="mt-3 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{form.reporteError}</p>
				{/if}
				<form
					method="POST"
					action="?/enviar_reporte"
					class="mt-4"
					use:enhance={() => {
						enviandoReporte = true;
						return async ({ update }) => {
							enviandoReporte = false;
							await update();
						};
					}}
				>
					<button
						type="submit"
						disabled={enviandoReporte}
						class="rounded-lg bg-[var(--sinsa-navy)] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[var(--sinsa-navy-deep)] disabled:opacity-60"
					>
						{enviandoReporte
							? 'Enviando…'
							: orden.reporte_enviado_at
								? 'Reenviar reporte al cliente'
								: 'Enviar reporte al cliente'}
					</button>
				</form>
			</div>
		{/if}

		{#if cancelable}
			<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-red-200">
				<h3 class="text-sm font-semibold tracking-wide text-red-800 uppercase">Cancelar orden</h3>
				<p class="mt-1 text-sm text-[var(--sinsa-grey)]">
					HU-18: solo desde Asignada. La orden dejará de verse en la app del técnico.
				</p>
				<form method="POST" action="?/cancelar" class="mt-4 space-y-3" use:enhance>
					<label class="block">
						<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Motivo</span>
						<textarea
							name="motivo"
							required
							minlength="5"
							rows="3"
							class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
							placeholder="Ej. Cliente reagendó por paro de planta"
						></textarea>
					</label>
					<button
						type="submit"
						class="rounded-lg bg-red-700 px-4 py-2.5 text-sm font-semibold text-white hover:bg-red-800"
					>
						Cancelar
					</button>
				</form>
			</div>
		{/if}
	</section>
</main>
