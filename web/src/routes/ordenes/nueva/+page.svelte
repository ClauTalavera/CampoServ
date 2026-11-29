<script lang="ts">
	import AppHeader from '#lib/components/AppHeader.svelte';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const hoy = new Date().toLocaleDateString('en-CA', { timeZone: 'America/Chihuahua' });
</script>

<main class="min-h-screen bg-[var(--sinsa-mist)]">
	<AppHeader nombre={data.perfil.nombre} titulo="Nueva orden" />

	<section class="mx-auto max-w-3xl px-6 py-8">
		<div class="rounded-2xl bg-white p-6 shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
			<div class="mb-3 h-1 w-16 rounded-full bg-[var(--sinsa-green)]"></div>
			<h2 class="text-lg font-semibold text-[var(--sinsa-navy)]">Crear orden de servicio</h2>
			<p class="mt-1 text-sm text-[var(--sinsa-grey)]">
				Al guardar se consulta el clima (Open-Meteo). Si la API falla, la orden se crea igual.
			</p>

			{#if data.plantas.length === 0}
				<p class="mt-4 rounded-lg bg-amber-50 px-3 py-2 text-sm text-amber-900">
					Primero registra al menos una planta en <a class="underline" href="/plantas">Plantas</a>.
				</p>
			{/if}

			{#if data.tecnicos.length === 0}
				<p class="mt-4 rounded-lg bg-amber-50 px-3 py-2 text-sm text-amber-900">
					No hay técnicos en perfiles. Revisa los usuarios de prueba.
				</p>
			{/if}

			{#if form?.error}
				<p class="mt-4 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{form.error}</p>
			{/if}

			<form method="POST" action="?/crear" class="mt-6 space-y-4">
				<label class="block">
					<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Planta</span>
					<select
						class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
						name="planta_id"
						required
						disabled={data.plantas.length === 0}
					>
						<option value="">Selecciona una planta</option>
						{#each data.plantas as planta}
							<option value={planta.id} selected={form?.planta_id === planta.id}>
								{planta.nombre} — {planta.cliente}
							</option>
						{/each}
					</select>
				</label>

				<label class="block">
					<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Técnico asignado</span>
					<select
						class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
						name="tecnico_id"
						required
						disabled={data.tecnicos.length === 0}
					>
						<option value="">Selecciona un técnico</option>
						{#each data.tecnicos as tecnico}
							<option value={tecnico.id} selected={form?.tecnico_id === tecnico.id}>
								{tecnico.nombre} ({tecnico.correo})
							</option>
						{/each}
					</select>
				</label>

				<label class="block">
					<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Fecha programada</span>
					<input
						class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
						type="date"
						name="fecha_programada"
						value={form?.fecha_programada ?? hoy}
						required
					/>
				</label>

				<label class="block">
					<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Descripción del trabajo</span>
					<textarea
						class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
						name="descripcion"
						rows="4"
						required
						placeholder="Ej. Mantenimiento preventivo de compresor">{form?.descripcion ?? ''}</textarea
					>
				</label>

				<button
					type="submit"
					class="rounded-lg bg-[var(--sinsa-navy)] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[var(--sinsa-navy-deep)] disabled:opacity-50"
					disabled={data.plantas.length === 0 || data.tecnicos.length === 0}
				>
					Crear orden
				</button>
			</form>
		</div>
	</section>
</main>
