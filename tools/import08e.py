"""Exercise reimport in a disposable copy. No in-place edits of admitted sources."""
import shutil,tempfile,subprocess,pathlib,sys,json
P=pathlib.Path
editor=r'C:\Games\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'
with tempfile.TemporaryDirectory() as folder:
 d=P(folder)/'game'
 shutil.copytree('game',d,ignore=shutil.ignore_patterns('.godot','*.pdb'))
 f=d/'private/appleB.glb.import'
 f.write_text(f.read_text().replace('nodes/root_scale=1.0','nodes/root_scale=2.0'))
 def run(*args):
  r=subprocess.run([editor,'--headless','--path',str(d),*args],capture_output=True,timeout=150)
  lines=(r.stdout+r.stderr).decode(errors='replace').splitlines()
  if r.returncode: print('\n'.join(lines[-15:]))
  r.check_returncode()
  return lines
 raw=(d/'private/appleB.glb').read_bytes()
 n=int.from_bytes(raw[12:16],'little')
 scene=json.loads(raw[20:20+n])
 buf=raw[28+n:]
 view=scene['bufferViews'][scene['images'][0]['bufferView']]
 offset=view['byteOffset']
 (d/'paint.png').write_bytes(buf[offset:offset+view['byteLength']])
 (d/'shape.bin').write_bytes(buf)
 scene['images']=[dict(uri='paint.png')]
 scene['buffers'][0]['uri']='shape.bin'
 (d/'external.gltf').write_text(json.dumps(scene))
 run('--import')
 probe=subprocess.run([editor,'--headless','--path',str(d),'--export-pack','Alderwick',str(P(folder)/'stale.zip')],capture_output=True,timeout=120)
 errors=(probe.stdout+probe.stderr).decode(errors='replace')
 print('STALE EXPORT exit',probe.returncode,[line for line in errors.splitlines() if 'Stale bounds' in line][:2])
 assert 'Stale bounds' in errors and 'EXPORT GUARD PASS' not in errors
 import zipfile
 with zipfile.ZipFile(P(folder)/'stale.zip') as z:
  assert not any(name.endswith('validated.catalog') for name in z.namelist())
  print('STALE PACK missing required runtime receipt confirmed')
 lines=run('--script',str(P('tools/scale08e.gd').resolve()))
 print('\n'.join(lines[-22:]))
 assert 'EXTERNAL PASS' in lines and not any('ERROR:' in l for l in lines)
 assert any('1511' in s and ('STALE' if 'before' in sys.argv else 'REJECTED') in s for s in lines)
