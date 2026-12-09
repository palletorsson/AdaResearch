"""Windows Godot 4.6. Use --source for rehearsal, or --candidate path/to/AdaResearch.pck.
Each scenario gets its own fresh APPDATA. An RC1 seed is produced by the actual RC1 pack.
"""
import argparse, hashlib, json, os, subprocess, tempfile
from pathlib import Path
from void_native_slot import acquire_native_slot
from void_trial_runtime import stage_runtime

ROOT = Path(__file__).resolve().parents[1]
PROBE = ROOT / "tools/probes/rc2_continuity.gd"
def digest(path):
    with path.open('rb') as f:
        h = hashlib.sha256()
        for data in iter(lambda: f.read(1048576), b''):
            h.update(data)
        return h.hexdigest()

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--godot', type=Path, default=Path.home()/'Desktop/Godot_v4.6-stable_win64.exe')
    p.add_argument('--rc1', type=Path, default=ROOT/'build/release/AdaResearch-1.0.0-rc1-Windows/AdaResearch.pck')
    g=p.add_mutually_exclusive_group(required=True)
    g.add_argument('--source',action='store_true')
    g.add_argument('--candidate',type=Path)
    p.add_argument('--only',choices=['blank','upgrade'])
    args=p.parse_args()
    base=ROOT/'ada_run/rc2-checks'
    base.mkdir(exist_ok=True,parents=True)
    out=Path(tempfile.mkdtemp(prefix='continuity-',dir=base))
    print(out,flush=True)
    target=args.candidate.resolve() if args.candidate else None
    rc1=args.rc1.resolve()
    if target and digest(target)==digest(rc1):
        p.error('Candidate matches RC1')
    report={'candidate':digest(target) if target else 'working tree','rc1':digest(rc1),'checks':{}}
    checks=report['checks']
    with acquire_native_slot('RC2 isolated continuity'):
        stage=stage_runtime(exclude_names={'.claude','.codex','ada_encyclopedia','output','reports_tmp','tmp','node_modules'}) if args.source else None
        if stage:
            # Match export_release_builds.py's application name, not the staging default.
            project=stage/'project.godot'
            project.write_text(project.read_text(encoding='utf8').replace('config/name="Ada Void Trial Test"','config/name="Ada Research"'),encoding='utf8')
        for case in ([args.only] if args.only else ['upgrade','blank']):
            profile=out/case
            profile.mkdir()
            tool='trace_bead' if case=='upgrade' else 'trace_free_spray'
            phases = ('create','migrate','resume') if case == 'upgrade' else ('create','resume','new')
            for phase in phases:
                pack=rc1 if case=='upgrade' and phase=='create' else target
                label=case+'-'+phase
                path=out/(label+'.json')
                env=dict(os.environ,APPDATA=str(profile),LOCALAPPDATA=str(profile),ADA_RC2_PROFILE=str(profile),
                         ADA_RC2_PHASE=phase,ADA_RC2_TOOL=tool,ADA_RC2_REPORT=path.as_posix())
                cmd=[args.godot,*(['--main-pack',pack] if pack else ['--path',stage]),'--xr-mode','off',
                     '--audio-driver','Dummy','--rendering-method','mobile','--rendering-driver','vulkan',
                     '--position','-8000,-8000','--resolution','640x360','--fixed-fps','60','--quit-after','1250','--script',
                     PROBE.as_posix(),'--','--no-bridges','--no-opening']
                with (out/(label+'.log')).open('wb') as log:
                    run=subprocess.run(cmd,cwd=out,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=300)
                result=json.loads(path.read_text(encoding='utf8')) if path.exists() else {}
                checks[label+'/process']=run.returncode==0 and 'complete' in result
                checks[label+'/script_errors_absent']=b'SCRIPT ERROR' not in (out/(label+'.log')).read_bytes()
                for k,v in result.items():
                    checks[label+'/'+k]=v['ok']
                print(label,run.returncode,[k for k,v in result.items() if not v['ok']],flush=True)
                photos={str(x.relative_to(profile)):(digest(x),digest(x.with_name('entry.json'))) for x in profile.rglob('view.jpg')
                        if x.stat().st_size>1000 and x.with_name('entry.json').is_file()}
                if phase=='create':
                    saved=photos
                    user_dir=result.get('isolated',{}).get('detail')
                    checks[label+'/journal_pair']=bool(saved)
                else:
                    checks[label+'/same_profile']=bool(user_dir) and user_dir==result.get('isolated',{}).get('detail')
                    checks[label+'/journal_intact']=bool(saved) and saved.items() <= photos.items()
                (out/'results.json').write_text(json.dumps(report,indent=2))
                if 'complete' not in result: break
    return int(not all(checks.values()))
if __name__=='__main__':
    raise SystemExit(main())
