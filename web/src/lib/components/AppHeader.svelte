<script lang="ts">
	import { enhance } from '$app/forms';
	import { page } from '$app/state';

	type Props = {
		nombre: string;
		titulo: string;
	};

	let { nombre, titulo }: Props = $props();

	const links = [
		{ href: '/tablero', label: 'Tablero' },
		{ href: '/plantas', label: 'Plantas' },
		{ href: '/ordenes/nueva', label: 'Nueva orden' }
	];
</script>

<header class="border-b-4 border-[var(--sinsa-green)] bg-[var(--sinsa-navy)] text-white">
	<div class="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-6 py-4">
		<div class="flex items-center gap-4">
			<img src="/brand/sinsa-logo.jpg" alt="SINSA" class="h-12 w-auto rounded-md bg-white p-1" />
			<div>
				<p
					class="font-[family-name:var(--font-display)] text-xs font-semibold tracking-[0.18em] text-[var(--sinsa-green)] uppercase"
				>
					CampoServ
				</p>
				<h1 class="text-xl font-bold">{titulo}</h1>
			</div>
		</div>
		<div class="flex flex-wrap items-center gap-3">
			<nav class="flex flex-wrap gap-2">
				{#each links as link}
					<a
						href={link.href}
						class="rounded-lg px-3 py-1.5 text-sm font-medium transition
							{page.url.pathname.startsWith(link.href)
							? 'bg-[var(--sinsa-green)] text-[var(--sinsa-navy-deep)]'
							: 'bg-white/10 text-white hover:bg-white/20'}"
					>
						{link.label}
					</a>
				{/each}
			</nav>
			<p class="text-sm text-white/85">{nombre}</p>
			<form method="POST" action="/logout" use:enhance>
				<button
					type="submit"
					class="rounded-lg border border-white/30 bg-white/10 px-3 py-1.5 text-sm font-medium text-white hover:bg-white/20"
				>
					Cerrar sesión
				</button>
			</form>
		</div>
	</div>
</header>
