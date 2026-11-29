<script lang="ts">
	import { enhance } from '$app/forms';
	import MapaPlanta from '#lib/components/MapaPlanta.svelte';

	export type Candidato = {
		latitud: number;
		longitud: number;
		displayName: string;
	};

	type Props = {
		titulo: string;
		nombreInicial: string;
		clienteInicial: string;
		correoInicial: string;
		direccionInicial: string;
		latitudInicial: string;
		longitudInicial: string;
		candidatos?: Candidato[];
		error?: string | null;
		aviso?: string | null;
		guardadoMsg?: string | null;
		submitGuardarLabel?: string;
		cancelHref?: string;
	};

	let {
		titulo,
		nombreInicial,
		clienteInicial,
		correoInicial,
		direccionInicial,
		latitudInicial,
		longitudInicial,
		candidatos = [],
		error = null,
		aviso = null,
		guardadoMsg = null,
		submitGuardarLabel = 'Guardar planta',
		cancelHref = '/plantas'
	}: Props = $props();

	let nombre = $state(nombreInicial);
	let cliente = $state(clienteInicial);
	let correo_contacto = $state(correoInicial);
	let direccion = $state(direccionInicial);
	let latitud = $state(latitudInicial);
	let longitud = $state(longitudInicial);
	let lista = $state<Candidato[]>(candidatos);
	let avisoLocal = $state(aviso);
	let errorLocal = $state(error);
	let elegidoLabel = $state<string | null>(null);
	let focusSeq = $state(0);

	// Cuando el padre trae nuevos candidatos (tras Ubicar con enhance), actualizar lista
	$effect(() => {
		lista = candidatos ?? [];
		avisoLocal = aviso;
		errorLocal = error;
	});

	const latNum = $derived(latitud !== '' && !Number.isNaN(Number(latitud)) ? Number(latitud) : null);
	const lngNum = $derived(longitud !== '' && !Number.isNaN(Number(longitud)) ? Number(longitud) : null);

	function elegirCandidato(c: Candidato) {
		const lat = Number(c.latitud);
		const lng = Number(c.longitud);

		console.log('[CampoServ] Resultado elegido — coordenadas', {
			latitud: lat,
			longitud: lng,
			displayName: c.displayName
		});

		if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
			errorLocal = 'Ese resultado no trae coordenadas válidas. Prueba otro o haz clic en el mapa.';
			return;
		}

		// Guardar como texto numérico limpio (el input/form envían esto al guardar)
		latitud = lat.toFixed(6);
		longitud = lng.toFixed(6);
		elegidoLabel = c.displayName;
		focusSeq += 1;
		errorLocal = null;
		avisoLocal = `Ubicación aplicada: ${lat.toFixed(5)}, ${lng.toFixed(5)}. Puedes arrastrar el marcador para afinar.`;
	}

	function onCoordsChange(lat: number, lng: number) {
		console.log('[CampoServ] Marcador movido — coordenadas', { latitud: lat, longitud: lng });
		latitud = lat.toFixed(6);
		longitud = lng.toFixed(6);
		elegidoLabel = 'Posición marcada en el mapa';
	}
</script>

<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
	<div class="mb-3 h-1 w-16 rounded-full bg-[var(--sinsa-green)]"></div>
	<h2 class="text-lg font-semibold text-[var(--sinsa-navy)]">{titulo}</h2>
	<p class="mt-1 text-sm text-[var(--sinsa-grey)]">
		1) Escribe la dirección y pulsa <strong>Buscar dirección</strong>. 2) Elige un resultado de la lista
		(eso mueve el mapa). 3) Ajusta el marcador si hace falta. 4) Guarda.
	</p>

	{#if guardadoMsg}
		<p class="mt-4 rounded-lg bg-emerald-50 px-3 py-2 text-sm text-emerald-800">{guardadoMsg}</p>
	{/if}
	{#if errorLocal}
		<p class="mt-4 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{errorLocal}</p>
	{/if}
	{#if avisoLocal}
		<p class="mt-4 rounded-lg bg-emerald-50 px-3 py-2 text-sm text-emerald-800">{avisoLocal}</p>
	{/if}
	{#if elegidoLabel}
		<p class="mt-2 text-sm text-[var(--sinsa-navy)]">
			<strong>Seleccionado:</strong> {elegidoLabel}
		</p>
	{/if}

	<form
		method="POST"
		class="mt-5 space-y-4"
		use:enhance={() => {
			return async ({ result, update }) => {
				// Tras guardar (redirect), seguir el flujo normal
				if (result.type === 'redirect') {
					await update();
					return;
				}

				// Tras "Buscar dirección": conservar lat/lng actuales del marcador
				const prevLat = latitud;
				const prevLng = longitud;

				await update({ reset: false });

				if (result.type === 'success' || result.type === 'failure') {
					const data = result.data as {
						candidatos?: Candidato[];
						aviso?: string;
						error?: string;
						nombre?: string;
						cliente?: string;
						correo_contacto?: string;
						direccion?: string;
					} | undefined;

					if (data?.nombre != null) nombre = data.nombre;
					if (data?.cliente != null) cliente = data.cliente;
					if (data?.correo_contacto != null) correo_contacto = data.correo_contacto;
					if (data?.direccion != null) direccion = data.direccion;
					if (data?.candidatos) lista = data.candidatos;
					if (data?.aviso) avisoLocal = data.aviso;
					if (data?.error) errorLocal = data.error;

					latitud = prevLat;
					longitud = prevLng;
				}
			};
		}}
	>
		<label class="block">
			<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Nombre</span>
			<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" name="nombre" bind:value={nombre} required />
		</label>
		<label class="block">
			<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Cliente</span>
			<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" name="cliente" bind:value={cliente} required />
		</label>
		<label class="block">
			<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Correo del contacto</span>
			<input
				class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
				type="email"
				name="correo_contacto"
				bind:value={correo_contacto}
				required
			/>
		</label>
		<label class="block">
			<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Dirección</span>
			<textarea
				class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
				name="direccion"
				rows="2"
				bind:value={direccion}
				required
				placeholder="Ej. Requena 13411, Haciendas del Real, Chihuahua"
			></textarea>
		</label>

		{#if lista.length > 0}
			<div class="rounded-lg border border-[var(--sinsa-navy)]/15 bg-[var(--sinsa-mist)] p-3">
				<p class="mb-2 text-sm font-semibold text-[var(--sinsa-navy)]">
					Elige un resultado (esto mueve el mapa)
				</p>
				<ul class="space-y-2">
					{#each lista as c, i}
						<li>
							<button
								type="button"
								class="w-full rounded-lg border border-slate-200 bg-white px-3 py-2 text-left text-sm hover:border-[var(--sinsa-green)]"
								onclick={() => elegirCandidato(c)}
							>
								<span class="font-medium text-[var(--sinsa-navy)]">Opción {i + 1}</span>
								<span class="mt-0.5 block text-[var(--sinsa-grey)]">{c.displayName}</span>
								<span class="mt-0.5 block text-xs text-[var(--sinsa-navy)]">
									lat {Number(c.latitud).toFixed(5)}, lng {Number(c.longitud).toFixed(5)}
								</span>
							</button>
						</li>
					{/each}
				</ul>
			</div>
		{/if}

		<div class="grid grid-cols-2 gap-3">
			<label class="block">
				<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Latitud</span>
				<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" name="latitud" bind:value={latitud} required />
			</label>
			<label class="block">
				<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Longitud</span>
				<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" name="longitud" bind:value={longitud} required />
			</label>
		</div>

		<div class="flex flex-wrap gap-3 pt-2">
			<button
				formaction="?/ubicar"
				class="rounded-lg border border-[var(--sinsa-navy)] px-4 py-2.5 text-sm font-semibold text-[var(--sinsa-navy)] hover:bg-slate-50"
			>
				Buscar dirección
			</button>
			<button
				formaction="?/guardar"
				class="rounded-lg bg-[var(--sinsa-navy)] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[var(--sinsa-navy-deep)]"
			>
				{submitGuardarLabel}
			</button>
			<a href={cancelHref} class="px-2 py-2.5 text-sm text-[var(--sinsa-grey)] underline">Cancelar</a>
		</div>
	</form>
</div>

<div>
	<h2 class="mb-3 text-lg font-semibold text-[var(--sinsa-navy)]">Mapa y geocerca (150 m)</h2>
	<p class="mb-3 text-sm text-[var(--sinsa-grey)]">
		Al elegir un resultado, el marcador y el círculo verde de 150 m deben saltar a ese punto.
	</p>
	{#if latNum != null && lngNum != null}
		<p class="mb-2 text-xs text-[var(--sinsa-navy)]">
			Coordenadas actuales del formulario: {latNum.toFixed(6)}, {lngNum.toFixed(6)}
		</p>
	{/if}
	<MapaPlanta
		latitud={latNum}
		longitud={lngNum}
		focusSeq={focusSeq}
		editable={true}
		onCoordsChange={onCoordsChange}
	/>
</div>
