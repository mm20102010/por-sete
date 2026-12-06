import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const exists = r => fs.existsSync(path.join(root, r));
const read = r => fs.readFileSync(path.join(root, r), 'utf8');
const errors = [];

const required = [
  'package.json',
  'capacitor.config.json',
  'public/index.html',
  'public/app.js',
  'public/game-core.js',
  'public/i18n.js',
  'public/platform.js',
  'public/privacy.html',
  'public/support.html',
  'ios/App/App.xcodeproj/project.pbxproj',
  'ios/App/App/Info.plist',
  'ios/App/App/PrivacyInfo.xcprivacy',
  'ios/App/Por Sete Watch App/ContentView.swift',
  'ios/App/Por Sete Watch App/GameEngine.swift',
  'ios/App/Por Sete Watch App/WatchGameMath.swift',
  'ios/App/Por Sete Watch App/WatchModels.swift',
  'ios/App/Por Sete Watch App/WatchSettings.swift',
  'ios/App/Por Sete Watch Complications/PorSeteComplications.swift',
  'ios/App/Por Sete Watch Complications/Localizable.xcstrings',
  'ios/App/Por Sete Watch Complications/PrivacyInfo.xcprivacy'
];

for (const r of required) {
  if (!exists(r)) errors.push(`ausente: ${r}`);
}

if (!errors.length) {
  const cfg = JSON.parse(read('capacitor.config.json'));
  if (cfg.appId !== 'br.com.mmregistro.porsete') errors.push('appId inesperado');
  if (cfg.webDir !== 'native-web') errors.push('webDir deve ser native-web');
  if (cfg.server?.url) errors.push('server.url não permitido');

  const app = read('public/app.js');
  if (!app.includes("!isNativeApp() && 'serviceWorker' in navigator")) {
    errors.push('service worker não está isolado do app nativo');
  }

  const platform = read('public/platform.js');
  if (!platform.includes("win?.location?.protocol === 'capacitor:'")) {
    errors.push('detecção capacitor:// ausente');
  }

  const pbx = read('ios/App/App.xcodeproj/project.pbxproj');
  for (const token of [
    'br.com.mmregistro.porsete',
    'br.com.mmregistro.porsete.watchkitapp',
    'br.com.mmregistro.porsete.watchkitapp.complications',
    'WATCHOS_DEPLOYMENT_TARGET = 10.0',
    'IPHONEOS_DEPLOYMENT_TARGET = 15.0'
  ]) {
    if (!pbx.includes(token)) errors.push(`Xcode sem ${token}`);
  }
  const pkg = JSON.parse(read('package.json'));
  const lock = JSON.parse(read('package-lock.json'));
  const versions = [...pbx.matchAll(/^\s*MARKETING_VERSION\s*=\s*([^;\r\n]+);\s*$/gm)].map(match => match[1].trim());
  if (!/^\d+\.\d+\.\d+$/.test(pkg.marketingVersion ?? '') || pkg.version !== pkg.marketingVersion || lock.version !== pkg.marketingVersion || lock.packages?.['']?.version !== pkg.marketingVersion || versions.length !== 6 || versions.some(version => version !== pkg.marketingVersion)) {
    errors.push('Versao divergente: package.json, package-lock.json e seis configuracoes nativas devem usar a mesma versao X.Y.Z');
  }
  const builds = [...pbx.matchAll(/^\s*CURRENT_PROJECT_VERSION\s*=\s*([^;\r\n]+);\s*$/gm)].map(match => match[1].trim());
  if (builds.length !== 6 || builds.some(build => !/^[1-9]\d*$/.test(build)) || new Set(builds).size !== 1) {
    errors.push('Xcode: CURRENT_PROJECT_VERSION deve ser um inteiro positivo e igual nas seis configuracoes nativas');
  }
  if (pbx.includes('br.com.mmregistro.dentes')) errors.push('bundle id do Dentes permaneceu');

  const watchContent = read('ios/App/Por Sete Watch App/ContentView.swift');
  for (const token of ['gearshape', 'startGame', 'decimalKey', 'submitAnswer']) {
    if (!watchContent.includes(token)) errors.push(`Watch sem ${token}`);
  }

  const watchDir = path.join(root, 'ios/App/Por Sete Watch App');
  for (const name of fs.readdirSync(watchDir).filter(n => n.endsWith('.swift'))) {
    const rel = `ios/App/Por Sete Watch App/${name}`;
    const source = read(rel);
    const requiresCombine = /\bObservableObject\b|@Published\b|\bobjectWillChange\b/.test(source);
    if (requiresCombine && !/^import Combine$/m.test(source)) {
      errors.push(`${rel} usa ObservableObject/@Published/objectWillChange sem import Combine`);
    }
  }

  try {
    const catalog = JSON.parse(read('ios/App/Por Sete Watch Complications/Localizable.xcstrings'));
    if (catalog.version !== '1.0') {
      errors.push('Localizable.xcstrings da complication sem version 1.0');
    }
    for (const key of ['/7', 'Por Sete', 'complication.name', 'complication.description']) {
      const entry = catalog.strings?.[key];
      if (!entry) {
        errors.push(`Localizable.xcstrings da complication sem chave: ${key}`);
        continue;
      }
      for (const lang of ['pt', 'en', 'es', 'ja', 'zh-Hans', 'zh-Hant', 'ko', 'de', 'fr', 'it']) {
        const value = entry.localizations?.[lang]?.stringUnit?.value;
        if (typeof value !== 'string' || value.length === 0) {
          errors.push(`Localizable.xcstrings: ${key} sem tradução ${lang}`);
        }
      }
    }
  } catch (error) {
    errors.push(`Localizable.xcstrings inválido: ${error.message}`);
  }

  const comp = read('ios/App/Por Sete Watch Complications/PorSeteComplications.swift');
  if (!comp.includes('PorSeteAppIcon')) errors.push('complication não usa ícone Por Sete');
}

if (process.argv.includes('--repo')) {
  for (const bad of ['.env', '.DS_Store']) {
    if (exists(bad)) errors.push(`arquivo sensível/resíduo: ${bad}`);
  }
}

if (errors.length) {
  console.error(errors.join('\n'));
  process.exit(1);
}
console.log('repository validation: OK');
