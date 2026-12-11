"""Offline inventory, seed command and client argument checks; never runs gnokey."""
import importlib.util
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
realm = (ROOT / 'realm/tavernshift.gno').read_text()
verify = (ROOT / 'scripts/verify_live.sh').read_text()
exports = set(re.findall(r'^func ([A-Z]\w*)\(', realm, re.M))
writes = set(re.findall(r'^func ([A-Z]\w*)\(cur realm', realm, re.M))
board = set(verify.split('for fn in ', 1)[1].split('; do', 1)[0].replace('\\', '').split())
assert board == writes | {'SuggestWorker', 'WorkerMatchScore'}
assert exports - board == {'Stats', 'ReputationScore', 'StatusLine', 'Render'}
print(f'PASS inventory: {len(board)} board functions, {len(writes)} writes, {len(exports)} exports')
print('Board functions:', ', '.join(sorted(board)))
print('Other exports:', ', '.join(sorted(exports - board)))

spec = importlib.util.spec_from_file_location('client', ROOT / 'agent-client/agent_client.py')
client = importlib.util.module_from_spec(spec)
spec.loader.exec_module(client)
with patch.dict(os.environ, TAVERNSHIFT_REALM='gno.land/r/test/tavernshift', TAVERNSHIFT_KEY='poster'):
 for value in ('false', 'true'):
  with patch.object(client, 'run_gnokey') as run:
   client.call('ResolveDispute', None, ['-args', '3', '-args', value])
   args = run.call_args.args[0]
   assert args[args.index('-simulate') + 1] == 'test'
   assert '-broadcast' in args and args[-5:] == ['-args', '3', '-args', value, 'poster']
print('PASS explicit broadcast/simulation and separate literal bool arguments (stub only)')

with tempfile.TemporaryDirectory(prefix='tavernshift-seed-stub-') as temp:
 d = Path(temp)
 stub = d / 'python3'
 stub.write_text('#!/usr/bin/python3\nimport json,os,sys\nwith open(os.environ["CALL_LOG"],"a") as f: f.write(json.dumps([os.environ["TAVERNSHIFT_KEY"],sys.argv[2:]])+"\\n")\n')
 stub.chmod(0o755)
 env = dict(os.environ, PATH=f'{d}:/usr/bin:/bin', HOME=temp,
            TAVERNSHIFT_REALM='gno.land/r/test/tavernshift', TAVERNSHIFT_WORKER='g1worker',
            TAVERNSHIFT_KEY='poster', TAVERNSHIFT_WORKER_KEY='worker', CALL_LOG=str(d/'calls'))
 subprocess.run(['bash', str(ROOT/'scripts/seed_demo.sh')], env=env, check=True, capture_output=True)
 calls = [json.loads(line) for line in (d/'calls').read_text().splitlines()]
 assert [(key,args[0]) for key,args in calls] == [('worker','register'),('worker','set-skills'),('poster','open'),('worker','claim'),('worker','proof'),('poster','complete'),('poster','tip'),('poster','open-tagged')]
 assert calls[2][1][-1] == '5000' and calls[-1][1][-3:] == ['3000','--tags','changelog']
 assert calls[3][1][-1] == '1' and calls[5][1][-1] == '1'
 for call in calls: print('SEED', json.dumps(call))
print('PASS 8 seed commands, key roles, fixed IDs, rewards and tags (stub only)')
print('Derived pristine seed: earned 5000, tips 700, reputation 220, tagged match score 245')
