"""Run from the Godot source root; requires Godot and relay's declared ws module."""
from pathlib import Path
import os,subprocess,sys,tempfile,time
root=Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='monsoon-native-rooms-') as t:
    tmp=Path(t); workers=[]
    relay=subprocess.Popen(['node',str(root/'online/relay/local.mjs')],stdout=subprocess.PIPE,text=True,env=dict(os.environ,PORT='0'))
    try:
        url=relay.stdout.readline().strip();assert url.startswith('ws://'),url
        for role in ('host','guest'):
            log=(tmp/(role+'.log')).open('w')
            proc=subprocess.Popen(['godot',*(['--display-driver','x11','--audio-driver','Dummy','--resolution','960x540','--rendering-method','gl_compatibility','--rendering-driver','opengl3'] if role=='guest' and os.getenv('MONSOON_SHOT') else ['--headless']),'--max-fps','60','--path',str(root),'--script','res://tests/ch1_coop_play_native.gd'],stdout=log,stderr=subprocess.STDOUT,env=dict(os.environ,MONSOON_TEST_ROLE=role,MONSOON_TEST_DIR=t,MONSOON_TEST_URL=url,XDG_DATA_HOME=str(tmp/role)))
            workers.append((role,proc,log))
        ok=True
        for role,proc,log in workers:
            try: proc.wait(timeout=130 if os.getenv("MONSOON_TEST_ROUTE")=="extended" else (120 if os.getenv('MONSOON_SHOT') else 35))
            except subprocess.TimeoutExpired: proc.kill();proc.wait()
            log.flush()
            output=(tmp/(role+'.log')).read_text(); print(output,flush=True)
            ok=ok and proc.returncode==0 and 'PASS INTEGRATED COOP' in output and 'SCRIPT ERROR' not in output and 'FAIL ' not in output
        sys.exit(not ok)
    finally:
        for _,p,l in workers:
            if p.poll() is None:p.kill()
            l.close()
        relay.terminate();relay.wait()
