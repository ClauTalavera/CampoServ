<script lang="ts">
	import AppHeader from '#lib/components/AppHeader.svelte';
	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<main class="min-h-screen bg-[var(--sinsa-mist)]">
	<AppHeader nombre={data.perfil.nombre} titulo="Plantas" />

	<section class="mx-auto max-w-6xl px-6 py-8">
		<div class="mb-6 flex flex-wrap items-center justify-between gap-3">
			<div>
				<div class="mb-2 h-1 w-16 rounded-full bg-[var(--sinsa-green)]"></div>
				<h2 class="text-lg font-semibold text-[var(--sinsa-navy)]">Plantas registradas</h2>
				<p class="text-sm text-[var(--sinsa-grey)]">Geocerca fija de 150 m alrededor del punto</p>
			</div>
			<a
				href="/plantas/nueva"
				class="rounded-lg bg-[var(--sinsa-navy)] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[var(--sinsa-navy-deep)]"
			>
				Nueva planta
			</a>
		</div>

		{#if data.error}
			<p class="mb-4 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{data.error}</p>
		{/if}

		{#if data.plantas.length === 0}
			<div class="rounded-2xl bg-white p-8 text-[var(--sinsa-grey)] shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				Aún no hay plantas. Crea la primera para poder asignar órdenes.
			</div>
		{:else}
			<div class="overflow-x-auto rounded-2xl bg-white shadow-sm ring-1 ring-[var(--sinsa-navy)]/10">
				<table class="min-w-full text-left text-sm">
					<thead class="bg-[var(--sinsa-navy)] text-white">
						<tr>
							<th class="px-4 py-3 font-semibold">Nombre</th>
							<th class="px-4 py-3 font-semibold">Cliente</th>
							<th class="px-4 py-3 font-semibold">Correo contacto</th>
							<th class="px-4 py-3 font-semibold">Dirección</th>
							<th class="px-4 py-3 font-semibold">Coords</th>
							<th class="px-4 py-3 font-semibold"></th>
						</tr>
					</thead>
					<tbody>
						{#each data.plantas as planta}
							<tr class="border-t border-slate-100">
								<td class="px-4 py-3 font-medium text-[var(--sinsa-navy)]">{planta.nombre}</td>
								<td class="px-4 py-3 text-[var(--sinsa-grey)]">{planta.cliente}</td>
								<td class="px-4 py-3 text-[var(--sinsa-grey)]">{planta.correo_contacto}</td>
								<td class="max-w-xs truncate px-4 py-3 text-[var(--sinsa-grey)]">{planta.direccion}</td>
								<td class="px-4 py-3 text-xs text-[var(--sinsa-grey)]">
									{planta.latitud.toFixed(5)}, {planta.longitud.toFixed(5)}
								</td>
								<td class="px-4 py-3 text-right">
									<a
										href={`/plantas/${planta.id}`}
										class="font-semibold text-[var(--sinsa-navy)] underline decoration-[var(--sinsa-green)] underline-offset-2"
									>
										Editar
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
