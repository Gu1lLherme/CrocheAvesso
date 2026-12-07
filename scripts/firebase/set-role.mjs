// Define o papel de um usuário (custom claim `role`) e espelha em users/{uid}.role.
//   node set-role.mjs <email> <admin|staff|customer>
// Requer GOOGLE_APPLICATION_CREDENTIALS apontando para a chave de serviço (NUNCA commitar).
import { initializeApp, applicationDefault, getApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const [email, role] = process.argv.slice(2);
if (!email || !['admin', 'staff', 'customer'].includes(role)) {
  console.error('Uso: node set-role.mjs <email> <admin|staff|customer>');
  process.exit(1);
}

initializeApp({ credential: applicationDefault() });
const user = await getAuth().getUserByEmail(email);
await getAuth().setCustomUserClaims(user.uid, { role });
await getFirestore(getApp(), 'avessodata').doc(`users/${user.uid}`).set({ role, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
console.log(`OK: ${email} (${user.uid}) agora é "${role}". Peça para sair e entrar de novo no app.`);
