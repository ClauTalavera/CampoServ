import type { Session, SupabaseClient, User } from '@supabase/supabase-js';
import type { Perfil } from '#lib/types';

declare global {
	namespace App {
		interface Locals {
			supabase: SupabaseClient;
			safeGetSession: () => Promise<{
				session: Session | null;
				user: User | null;
				perfil: Perfil | null;
			}>;
		}
		interface PageData {
			session: Session | null;
			user: User | null;
			perfil: Perfil | null;
		}
	}
}

export {};
