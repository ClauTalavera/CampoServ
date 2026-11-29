import { defineEnvVars } from '@sveltejs/kit/env';

export const variables = defineEnvVars({
	SUPABASE_URL: { public: true },
	SUPABASE_ANON_KEY: { public: true },
	/** Privadas: solo servidor. Nunca en el cliente ni en GitHub. */
	BREVO_API_KEY: { public: false },
	BREVO_FROM_EMAIL: { public: false },
	BREVO_FROM_NAME: { public: false }
});
