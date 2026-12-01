import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';
import os from 'node:os';
import { execFileSync } from 'node:child_process';

test('Duo: native prepare adds the stylesheet only to the generated iOS assets, idempotently', async () => {
  const root = await fs.mkdtemp(path.join(os.tmpdir(), 'por-sete-duo-'));
  try {
    await fs.cp('public', path.join(root, 'public'), { recursive: true });
    await fs.mkdir(path.join(root, 'scripts'));
    await fs.mkdir(path.join(root, 'ios'));
    await fs.copyFile('scripts/native-prepare.mjs', path.join(root, 'scripts/native-prepare.mjs'));
    await fs.copyFile('ios/duo-game.css', path.join(root, 'ios/duo-game.css'));
    const original = await fs.readFile(path.join(root, 'public/styles.css'), 'utf8');
    const duo = await fs.readFile(path.join(root, 'ios/duo-game.css'), 'utf8');
    for (let run = 0; run < 2; run++) {
      execFileSync(process.execPath, [path.join(root, 'scripts/native-prepare.mjs')], { cwd: root });
      assert.equal(await fs.readFile(path.join(root, 'native-web/styles.css'), 'utf8'), original + '\n' + duo);
      assert.equal(await fs.readFile(path.join(root, 'public/styles.css'), 'utf8'), original);
      for (const name of await fs.readdir(path.join(root, 'public'), { recursive: true, withFileTypes: true })) {
        if (!name.isFile()) continue;
        const relative = path.relative(path.join(root, 'public'), path.join(name.parentPath, name.name));
        if (relative === 'styles.css') continue;
        assert.deepEqual(await fs.readFile(path.join(root, 'native-web', relative)), await fs.readFile(path.join(root, 'public', relative)));
      }
    }
  } finally {
    await fs.rm(root, { recursive: true, force: true });
  }
});

test('Native home centering applies to all viewport sizes and only the menu', async () => {
  const duo = await fs.readFile('ios/duo-game.css', 'utf8');
  const firstRule = duo.replace(/^\/\*[\s\S]*?\*\/\s*/, '').split('}')[0];
  assert.equal(firstRule.trim(), '.app-shell > .screen:has(> #startButton):has(> #recordsButton) {\n  margin-block: auto;');
  const app = await fs.readFile('public/app.js', 'utf8');
  assert.equal((app.match(/id="startButton"/g) || []).length, 1);
  assert.equal((app.match(/id="recordsButton"/g) || []).length, 1);
});
