#!/bin/sh
# The `cwa` version checks rank pre-releases: alpha < beta < rc < release. Needs node only.
# Usage: packages/create-cwa/test/versions.sh
set -eu

cd "$(dirname "$0")/../bin"
node --input-type=module -e "
import { isOlder, lockedVersion } from './versions.js'
const cases = [
  // [version, than, older?]
  ['2.0.0-beta.1', '2.0.0-alpha.70', false],
  ['2.0.0-alpha.70', '2.0.0-beta.1', true],
  ['2.0.0-alpha.9', '2.0.0-alpha.70', true],
  ['2.0.0-alpha.70', '2.0.0-alpha.70', false],
  ['2.0.0-rc.1', '2.0.0-beta.9', false],
  ['2.0.0', '2.0.0-rc.3', false],
  ['2.0.0-rc.3', '2.0.0', true],
  ['^2.0.0-alpha.88', '2.0.0-alpha.73', false],
  ['^2.0.0-beta.2', '2.0.0-alpha.88', false],
  ['v2.0.0-beta.1', '2.0.0-beta.1', false],
  ['2.1.0-alpha.1', '2.0.0', false],
  ['1.9.9', '2.0.0-alpha.1', true],
  ['0', '2.0.0-alpha.1', true],
  ['latest', '2.0.0-alpha.80', false],
  ['next', '2.0.0-alpha.80', false],
  ['*', '2.0.0-alpha.80', false],
  ['file:./local/cwa-nuxt-2.0.0-alpha.1.tgz', '2.0.0-alpha.80', false],
  ['link:../cwa-nuxt-3-module', '2.0.0-alpha.80', false],
  ['git+https://example.com/x.git#v1', '2.0.0-alpha.80', false],
  ['>=2.0.0-alpha.70', '2.0.0-alpha.80', true],
]
let failed = 0
for (const [version, than, older] of cases) {
  if (isOlder(version, than) !== older) { console.error('FAIL: isOlder(' + version + ', ' + than + ') should be ' + older); failed++ }
}
const lock = [
  'importers:', '', '  .:', '    dependencies:',
  \"      '@cwa/nuxt':\", '        specifier: ^2.0.0-alpha.88', '        version: 2.0.0-beta.1(e5b222d22576e78715a447b4d7b74222)',
  '      nuxt:', '        specifier: ^4.6.4', '        version: 4.6.4(@types/node@24.0.0)',
  \"      '@cwa/linked':\", '        specifier: link:../linked', '        version: link:../linked',
].join('\\n')
const locked = [['@cwa/nuxt', '2.0.0-beta.1'], ['nuxt', '4.6.4'], ['@cwa/linked', undefined], ['@cwa/missing', undefined]]
for (const [name, version] of locked) {
  if (lockedVersion(lock, name) !== version) { console.error('FAIL: lockedVersion(' + name + ') should be ' + version + ', got ' + lockedVersion(lock, name)); failed++ }
}
if (failed) process.exit(1)
console.log('ok:   version order (' + cases.length + ' cases) and locked versions (' + locked.length + ')')
"
