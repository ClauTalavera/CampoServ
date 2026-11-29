<script lang="ts">
	import AppHeader from '#lib/components/AppHeader.svelte';
	import PlantaFormMapa from '#lib/components/PlantaFormMapa.svelte';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();
</script>

<main class="min-h-screen bg-[var(--sinsa-mist)]">
	<AppHeader nombre={data.perfil.nombre} titulo="Nueva planta" />

	<section class="mx-auto grid max-w-6xl gap-6 px-6 py-8 lg:grid-cols-2">
		<PlantaFormMapa
			titulo="Datos de la planta"
			nombreInicial={form?.nombre ?? ''}
			clienteInicial={form?.cliente ?? ''}
			correoInicial={form?.correo_contacto ?? ''}
			direccionInicial={form?.direccion ?? ''}
			latitudInicial={form?.latitud ?? ''}
			longitudInicial={form?.longitud ?? ''}
			candidatos={form?.candidatos ?? []}
			error={form?.error ?? null}
			aviso={form?.aviso ?? null}
			submitGuardarLabel="Guardar planta"
		/>
	</section>
</main>
