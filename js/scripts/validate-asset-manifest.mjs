import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const appRoot = path.resolve(here, '..');
const manifestPath = path.join(appRoot, 'assets', 'manifest.json');
const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));
const fail = message => { console.error(`[aurora-assets] ERROR: ${message}`); process.exitCode = 1; };

if (manifest.schema_version !== '1.0.0') fail('unsupported or missing schema_version');
if (manifest.project !== 'aurora-squadron-2d') fail('unexpected project identifier');
if (manifest.runtime !== 'native-canvas-2d') fail('unexpected runtime identifier');
if (manifest.logical_canvas?.width !== 360 || manifest.logical_canvas?.height !== 640) fail('logical canvas must remain 360×640');
if (!Array.isArray(manifest.assets) || manifest.assets.length === 0) fail('assets must be a non-empty array');

const ids = new Set();
const allowedStatus = new Set(['planned', 'vector-prototype', 'procedural-prototype', 'existing-code-effect', 'in-production', 'ready']);
for (const [index, asset] of (manifest.assets || []).entries()) {
  const prefix = `assets[${index}]`;
  if (!asset.id || typeof asset.id !== 'string') fail(`${prefix}: missing stable id`);
  else if (ids.has(asset.id)) fail(`${prefix}: duplicate id ${asset.id}`);
  else ids.add(asset.id);
  if (!asset.family || !asset.priority || !asset.status) fail(`${prefix}: family, priority and status are required`);
  if (!allowedStatus.has(asset.status)) fail(`${prefix}: invalid status ${asset.status}`);
  if (!asset.license) fail(`${prefix}: license/provenance field is required`);
  if (!asset.dimensions || Object.values(asset.dimensions).some(v => typeof v === 'number' && (!Number.isFinite(v) || v <= 0))) fail(`${prefix}: dimensions must be positive finite values`);
  if (asset.status === 'ready') {
    if (!asset.runtime_path) fail(`${prefix}: ready assets need runtime_path`);
    else if (!fs.existsSync(path.resolve(appRoot, asset.runtime_path))) fail(`${prefix}: runtime file does not exist: ${asset.runtime_path}`);
    if (asset.license === 'pending') fail(`${prefix}: ready asset cannot have pending license`);
    if (asset.campaign !== 'all' && asset.historical_review !== 'approved') fail(`${prefix}: historical asset requires approved historical_review`);
  }
}

if (process.exitCode) process.exit(process.exitCode);
console.log(`[aurora-assets] Manifest valid: ${ids.size} assets; production-ready: ${(manifest.assets || []).filter(a => a.status === 'ready').length}.`);
