<script lang="ts">
	import AppHeader from '#lib/components/AppHeader.svelte';
	import PlantaFormMapa from '#lib/components/PlantaFormMapa.svelte';
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	const guardadoMsg = $derived(
		data.guardado
			? `Cambios guardados. Ubicación en base de datos: ${Number(data.planta.latitud).toFixed(5)}, ${Number(data.planta.longitud).toFixed(5)}`
			: null
	);
</script>

<main class="min-h-screen bg-[var(--sinsa-mist)]">
	<AppHeader nombre={data.perfil.nombre} titulo="Editar planta" />

	<section class="mx-auto grid max-w-6xl gap-6 px-6 py-8 lg:grid-cols-2">
		<PlantaFormMapa
			titulo={data.planta.nombre}
			nombreInicial={form?.nombre ?? data.planta.nombre}
			clienteInicial={form?.cliente ?? data.planta.cliente}
			correoInicial={form?.correo_contacto ?? data.planta.correo_contacto}
			direccionInicial={form?.direccion ?? data.planta.direccion}
			latitudInicial={form?.latitud ?? String(data.planta.latitud)}
			longitudInicial={form?.longitud ?? String(data.planta.longitud)}
			candidatos={form?.candidatos ?? []}
			error={form?.error ?? null}
			aviso={form?.aviso ?? null}
			guardadoMsg={guardadoMsg}
			submitGuardarLabel="Guardar cambios"
		/>
	</section>
</main>
