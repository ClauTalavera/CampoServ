<script lang="ts">
	import type { PageProps } from './$types';

	let { data, form }: PageProps = $props();

	let correo = $state(form?.correo ?? 'coordinador@sinsa.test');
	let password = $state('');
</script>

<main class="login-shell flex min-h-screen items-center justify-center p-6">
	<div class="w-full max-w-md rounded-2xl bg-white p-8 shadow-lg ring-1 ring-[#002d5a]/10">
		<img
			src="/brand/sinsa-logo.jpg"
			alt="SINSA — Mantenimiento de Equipos Industriales"
			class="mx-auto h-auto w-56 max-w-full"
		/>

		<div class="mt-6 text-center">
			<p
				class="font-[family-name:var(--font-display)] text-sm font-semibold tracking-[0.2em] text-[var(--sinsa-green)] uppercase"
			>
				CampoServ
			</p>
			<h1 class="mt-1 text-2xl font-bold text-[var(--sinsa-navy)]">Panel de coordinación</h1>
			<p class="mt-2 text-[var(--sinsa-grey)]">Inicia sesión para gestionar plantas y órdenes</p>
		</div>

		{#if data.aviso === 'tecnico'}
			<p class="mt-4 rounded-lg border border-amber-200 bg-amber-50 px-3 py-2 text-sm text-amber-900">
				Los técnicos usan la app Android, no este panel web.
			</p>
		{/if}

		{#if form?.error}
			<p class="mt-4 rounded-lg border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-700">
				{form.error}
			</p>
		{/if}

		<div class="mt-4 rounded-lg border border-[var(--sinsa-green)]/40 bg-[#f4faec] px-3 py-2 text-sm text-[var(--sinsa-navy)]">
			<p class="font-semibold">Cuenta de prueba (coordinadora)</p>
			<p class="mt-1 break-all">Correo: <code>coordinador@sinsa.test</code></p>
			<p class="mt-1 text-[var(--sinsa-grey)]">
				La contraseña está solo en el archivo local de credenciales (no se publica en GitHub).
			</p>
		</div>

		<form method="POST" action="?/login" class="mt-6 space-y-4">
			<label class="block">
				<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Correo</span>
				<input
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2.5 outline-none focus:border-[var(--sinsa-green)] focus:ring-2 focus:ring-[var(--sinsa-green)]/30"
					type="email"
					name="correo"
					bind:value={correo}
					required
					autocomplete="username"
				/>
			</label>

			<label class="block">
				<span class="text-sm font-semibold text-[var(--sinsa-navy)]">Contraseña</span>
				<input
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2.5 outline-none focus:border-[var(--sinsa-green)] focus:ring-2 focus:ring-[var(--sinsa-green)]/30"
					type="password"
					name="password"
					bind:value={password}
					required
					autocomplete="current-password"
				/>
			</label>

			<button
				type="submit"
				class="w-full rounded-lg bg-[var(--sinsa-navy)] px-4 py-3 font-semibold text-white transition hover:bg-[var(--sinsa-navy-deep)] focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[var(--sinsa-green)]"
			>
				Entrar
			</button>
		</form>

		<p class="mt-6 text-center text-xs text-[var(--sinsa-grey)]">
			Servicios Industriales del Norte · Chihuahua
		</p>
	</div>
</main>

<style>
	.login-shell {
		background:
			radial-gradient(circle at 15% 20%, rgb(140 198 63 / 0.18), transparent 40%),
			radial-gradient(circle at 85% 80%, rgb(0 45 90 / 0.18), transparent 45%),
			linear-gradient(160deg, #eef3f8 0%, #f7fafc 55%, #e8f0e2 100%);
	}
</style>
