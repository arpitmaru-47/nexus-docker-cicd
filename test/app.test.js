
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

test('Application HTML exists', () => {
    assert.equal(fs.existsSync('src/index.html'), true);
});

test('Application has correct title', () => {
    const html = fs.readFileSync('src/index.html', 'utf8');
    assert.match(html, /NEXUS Docker CI\/CD/);
});

test('Application health status exists', () => {
    const html = fs.readFileSync('src/index.html', 'utf8');
    assert.match(html, /Status: Healthy/);
});
