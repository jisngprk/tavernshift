import subprocess,tempfile,time,urllib.request,os,pathlib,re
root=pathlib.Path(__file__).resolve().parents[2]; env=dict(os.environ,GNOROOT='/home/hatch/gno-src')
with tempfile.TemporaryDirectory(prefix='tavernshift-gnodev-') as d:
 with open(d+'/private.log','w') as log:
  p=subprocess.Popen(['/home/hatch/.gno/bin/gnodev','local','-root',env['GNOROOT'],'-home',d+'/keys','-no-watch','-node-rpc-listener','127.0.0.1:26661','-web-listener','127.0.0.1:8892','./realm'],stdout=log,stderr=log,env=env,cwd=root)
  try:
   for i in range(80):
    try:
     with urllib.request.urlopen('http://127.0.0.1:8892/r/dev/tavernshift',timeout=2) as r: board=r.read().decode(); code=r.status
     break
    except Exception: time.sleep(.5)
   else: raise RuntimeError('gnodev not ready; private log not copied')
   with urllib.request.urlopen('http://127.0.0.1:8892/r/dev/tavernshift$help') as r: actions=r.read().decode(); acode=r.status
   pathlib.Path('/tmp/tavernshift-actions.html').write_text(actions)
   pathlib.Path('/tmp/tavernshift-board.html').write_text(board)
   names=set(re.findall(r'id="func-([A-Za-z]+)"',actions))
   expected=set(re.findall(r'^func ([A-Z]\w*)\(', (root/'realm/tavernshift.gno').read_text(),re.M))
   assert names == expected - {'SuggestWorker'}, (names,expected)
   with urllib.request.urlopen('http://127.0.0.1:8892/r/dev/tavernshift$source&file=tavernshift.gno') as r: source=r.read().decode(); scode=r.status
   pathlib.Path('/tmp/tavernshift-source.html').write_text(source)
   assert all(name in source for name in expected), 'source export missing'
   summary=f'Local gnodev only; no Onyx calls.\nBoard HTTP {code}\nActions HTTP {acode}\nSource HTTP {scode}, all 20 export names present.\nSuggestWorker has no Actions card in this installed UI.\nActions exports ({len(names)}): '+', '.join(sorted(names))+'\n'
   (root/'evidence/wave2-loop2/gnodev.txt').write_text(summary)
   print(summary)
  finally:
   p.terminate()
   try:p.wait(timeout=10)
   except subprocess.TimeoutExpired:p.kill();p.wait()
print('Local process stopped; temporary keys and private startup log removed.')
