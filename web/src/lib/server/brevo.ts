import { BREVO_API_KEY, BREVO_FROM_EMAIL, BREVO_FROM_NAME } from '$app/env/private';

export type EmailPayload = {
	toEmail: string;
	toName?: string;
	subject: string;
	html: string;
};

/**
 * Envío transaccional vía Brevo (servidor únicamente).
 * Free: ~300 correos/día, sin tarjeta.
 */
export async function sendTransactionalEmail(
	payload: EmailPayload
): Promise<{ ok: true; messageId: string | null } | { ok: false; error: string }> {
	const apiKey = BREVO_API_KEY?.trim();
	const fromEmail = BREVO_FROM_EMAIL?.trim();
	const fromName = (BREVO_FROM_NAME?.trim() || 'CampoServ SINSA').trim();

	if (!apiKey) {
		return {
			ok: false,
			error: 'Falta BREVO_API_KEY en web/.env (no la subas a GitHub).'
		};
	}
	if (!fromEmail) {
		return {
			ok: false,
			error: 'Falta BREVO_FROM_EMAIL en web/.env (el remitente verificado en Brevo).'
		};
	}

	try {
		const res = await fetch('https://api.brevo.com/v3/smtp/email', {
			method: 'POST',
			headers: {
				accept: 'application/json',
				'content-type': 'application/json',
				'api-key': apiKey
			},
			body: JSON.stringify({
				sender: { name: fromName, email: fromEmail },
				to: [{ email: payload.toEmail, name: payload.toName || payload.toEmail }],
				subject: payload.subject,
				htmlContent: payload.html
			}),
			signal: AbortSignal.timeout(20000)
		});

		const body = (await res.json().catch(() => ({}))) as {
			messageId?: string;
			message?: string;
			code?: string;
		};

		if (!res.ok) {
			const detalle = body.message || body.code || res.statusText || `HTTP ${res.status}`;
			return { ok: false, error: `Brevo rechazó el envío: ${detalle}` };
		}

		return { ok: true, messageId: body.messageId ?? null };
	} catch (e) {
		const msg = e instanceof Error ? e.message : 'Error de red';
		return { ok: false, error: `No se pudo contactar a Brevo: ${msg}` };
	}
}
