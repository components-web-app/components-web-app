#!/bin/sh
# The `cwa` version checks rank pre-releases: alpha < beta < rc < release. Needs node only.
# Usage: packages/create-cwa/test/versions.sh
set -eu

cd "$(dirname "$0")/../bin"
node --input-type=module -e "
import { isOlder } from './versions.js'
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
]
let failed = 0
for (const [version, than, older] of cases) {
  if (isOlder(version, than) !== older) { console.error('FAIL: isOlder(' + version + ', ' + than + ') should be ' + older); failed++ }
}
if (failed) process.exit(1)
console.log('ok:   version order (' + cases.length + ' cases)')
"
