// Envia as músicas dos arquivos a.json, b.json... para o Firestore.
//   node migrar.mjs            só confere os arquivos, não envia nada
//   node migrar.mjs --enviar   faz login e envia

import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createInterface } from 'node:readline/promises';

// Cole aqui o firebaseConfig do painel do Firebase
const firebaseConfig = {
  apiKey: API_KEY,
  authDomain: AUTH_DOMAIN,
  projectId: PROJECT_ID,
  appId: APP_ID,
};

const pasta = fileURLToPath(new URL('../../LetrasIBBAF/data/musicas/', import.meta.url));
const enviar = process.argv.includes('--enviar');

const musicas = [];
const problemas = [];
const ids = new Map();

for (const arquivo of readdirSync(pasta).filter((f) => f.endsWith('.json'))) {
  const texto = readFileSync(join(pasta, arquivo), 'utf8').replace(/^\uFEFF/, '');
  for (const m of JSON.parse(texto)) {
    const onde = `${arquivo}: "${m.nome}" (id ${m.id})`;
    if (!m.nome || !m.letra || m.id === undefined) problemas.push(`Incompleta: ${onde}`);
    else if (ids.has(String(m.id))) problemas.push(`Id repetido: ${onde} e ${ids.get(String(m.id))}`);
    else {
      ids.set(String(m.id), onde);
      musicas.push({ id: Number(m.id), nome: m.nome.trim(), letra: m.letra });
    }
  }
}

console.log(`${musicas.length} músicas prontas em ${pasta}`);
problemas.forEach((p) => console.log(p));

if (problemas.length) {
  console.log('Corrija os problemas acima antes de enviar.');
  process.exit(1);
}
if (!enviar) {
  console.log('Nada foi enviado. Para enviar: node migrar.mjs --enviar');
  process.exit(0);
}

const { initializeApp } = await import('firebase/app');
const { getAuth, signInWithEmailAndPassword } = await import('firebase/auth');
const { getFirestore, doc, setDoc, terminate } = await import('firebase/firestore');

const app = initializeApp(firebaseConfig);
const terminal = createInterface({ input: process.stdin, output: process.stdout });
const email = await terminal.question('E-mail do admin: ');
const senha = await terminal.question('Senha do app (vai aparecer na tela): ');
terminal.close();

await signInWithEmailAndPassword(getAuth(app), email.trim(), senha);
const db = getFirestore(app);

// merge: rodar de novo não apaga campos criados depois, como a cifra
let enviadas = 0;
for (const m of musicas) {
  await setDoc(doc(db, 'musicas', String(m.id)), m, { merge: true });
  enviadas++;
}
console.log(`${enviadas} músicas enviadas.`);
await terminate(db);
process.exit(0);
