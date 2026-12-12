import { readFile } from 'node:fs/promises';

const [project] = process.argv.slice(2);
const emulator = process.env.FIRESTORE_EMULATOR_HOST;
const token = emulator ? 'owner' : process.env.FIRESTORE_ACCESS_TOKEN;

if (!project || !/^[a-z][a-z0-9-]+$/.test(project) || !token) {
  throw new Error(
    'Pass the Firebase project ID and set FIRESTORE_EMULATOR_HOST or FIRESTORE_ACCESS_TOKEN.',
  );
}
if (emulator && (!/^(localhost|127\.0\.0\.1):\d+$/.test(emulator) || !project.startsWith('demo-'))) {
  throw new Error('Use a local emulator address and a demo- project ID.');
}

function field(value) {
  if (value === null) return { nullValue: null };
  if (typeof value === 'string') return { stringValue: value };
  if (typeof value === 'number') {
    return Number.isInteger(value)
      ? { integerValue: String(value) }
      : { doubleValue: value };
  }
  if (Array.isArray(value)) return { arrayValue: { values: value.map(field) } };
  return { mapValue: { fields: fields(value) } };
}

function fields(data) {
  return Object.fromEntries(
    Object.entries(data).map(([key, value]) => [key, field(value)]),
  );
}

const profiles = JSON.parse(
  await readFile(new URL('./public-profiles.json', import.meta.url), 'utf8'),
);
const database = `projects/${project}/databases/(default)`;
const base = emulator ? `http://${emulator}` : 'https://firestore.googleapis.com';
const writes = Object.entries(profiles).map(([id, profile]) => ({
  update: { name: `${database}/documents/publicProfiles/${id}`, fields: fields(profile) },
}));
const result = await fetch(`${base}/v1/${database}/documents:commit`, {
  method: 'POST',
  headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
  body: JSON.stringify({ writes }),
});
if (!result.ok) throw new Error(`Firestore returned ${result.status}: ${await result.text()}`);
console.log(`Seeded ${writes.length} demo profiles in ${project}.`);
