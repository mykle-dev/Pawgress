// Runs every test against the addon, some at a time. Exit code 1 if one fails.
const fs = require('fs'), path = require('path'), os = require('os'), { execFile } = require('child_process');
const root = path.join(__dirname, '..');
const tests = fs.readdirSync(__dirname).filter(f => f.endsWith('.lua'));
let next = 0, ok = 0, bad = 0;
function run() {
    const file = tests[next++];
    if (!file) return;
    execFile(process.execPath, [path.join(__dirname, 'run.js'), root, path.join(root, 'Pawgress'), file], { timeout: 180000, maxBuffer: 1e8 }, (err, out) => {
        ok += (out.match(/^ok/gm) || []).length;
        const wrong = out.split('\n').filter(l => /FAIL|ERROR/.test(l));
        if (err || wrong.length) { bad++; console.log(file + ': ' + (wrong.join('\n  ') || err.message)); }
        run();
    });
}
for (let i = 0; i < Math.max(2, os.cpus().length - 2); i++) run();
process.on('exit', () => { console.log(`${tests.length} tests, ${ok} checks ok, ${bad} tests failed`); if (bad) process.exitCode = 1; });
