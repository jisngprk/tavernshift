"""Run verifier against captured localhost HTML, never Onyx. Args: fixture directory."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
fixtures = Path(sys.argv[1])
with tempfile.TemporaryDirectory() as temp:
 d = Path(temp)
 curl = d / 'curl'
 curl.write_text('''#!/usr/bin/python3
import os,sys
from pathlib import Path
args=sys.argv[1:]; url=next(a for a in args if a.startswith('https://'))
name='actions' if '$help' in url else 'source' if '$source' in url else 'board'
text=(Path(os.environ['FIXTURES'])/('tavernshift-'+name+'.html')).read_text()
if os.environ.get('MISSING_COUNTS') and name=='board': text=text.replace('Agents:', 'Missing:')
if os.environ.get('MISSING_ACTION') and name=='actions': text=text.replace('id="func-ResolveDispute"','id="missing"')
Path(args[args.index('-o')+1]).write_text(text)
''')
 curl.chmod(0o755)
 python = d / 'python3'
 python.write_text('''#!/usr/bin/python3
import io,os,runpy,sys
from pathlib import Path
from unittest.mock import patch
if len(sys.argv)>1 and sys.argv[1].endswith('agent_client.py'):
 target=sys.argv[1];sys.argv=sys.argv[1:]
 with patch('urllib.request.urlopen',return_value=io.BytesIO((Path(os.environ['FIXTURES'])/'tavernshift-board.html').read_bytes())):
  runpy.run_path(target,run_name='__main__')
else: os.execv('/usr/bin/python3',['python3']+sys.argv[1:])
''')
 python.chmod(0o755)
 env=dict(os.environ,PATH=f'{d}:/usr/bin:/bin',TAVERNSHIFT_REALM='gno.land/r/dev/tavernshift',FIXTURES=str(fixtures))
 for missing in (False,True):
  r=subprocess.run(['bash',str(root/'scripts/verify_live.sh')],env=dict(env,**({'MISSING_ACTION':'1'} if missing else {})),capture_output=True,text=True)
  assert r.returncode == (1 if missing else 0),r.stdout+r.stderr
  if missing: assert 'FAIL  board function ResolveDispute' in r.stdout
  print('PASS fixture:', 'missing ResolveDispute card rejected' if missing else 'actual local Content/Actions/Source accepted')
  if not missing:print(r.stdout)

import importlib.util
import io
from unittest.mock import patch
spec = importlib.util.spec_from_file_location('client', root/'agent-client/agent_client.py')
client = importlib.util.module_from_spec(spec)
spec.loader.exec_module(client)
with patch.dict(os.environ, TAVERNSHIFT_REALM='gno.land/r/dev/tavernshift'):
 with patch.object(client.urllib.request, 'urlopen', return_value=io.BytesIO(b'<html>No board here</html>')):
  try: client.status()
  except SystemExit as error: assert error.code == 1
  else: raise AssertionError('missing counts accepted')
print('PASS missing board counts fail client status')
