#!/usr/bin/env python3
"""Guarded automatic sync and release. Build without write permissions; publish on a separate runner."""
import json, os, plistlib, re, subprocess, sys, tempfile
from pathlib import Path
REPO = 'oooooohmygad/MotoLink'
UPSTREAM = 'https://github.com/xmz28/CarWithin.git'
INFO = 'App/Info.plist'
MANIFEST = 'Tools/motolink-protected.json'
KEEP = 'App/BundledIdentity/.gitkeep'
REF = 'refs/heads/motolink-auto-candidate'
os.chdir(Path(__file__).resolve().parents[1])
def run(*args, check=True, **kw):
    return subprocess.run(args, check=check, **kw)
def git(*args):
    return subprocess.check_output(['git', *args]).decode().strip()
def blob(ref,path):
    return subprocess.check_output(['git','show',f'{ref}:{path}'])
def paths(ref):
    return set(git('ls-tree','-r','--name-only','-z',ref).split('\0'))-{''}
def require(ok,msg):
    if not ok: raise SystemExit(msg)
def version(v):
    require(re.fullmatch(r'(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)',v),'Invalid version')
    return tuple(map(int,v.split('.')))
def release_tag(info):
    return 'v'+info['CFBundleShortVersionString']+'-build'+info['CFBundleVersion']
def preserved(p,protected):
    return (p in protected or p in {INFO,MANIFEST,'README.md','CHANGELOG.md','LICENSE','THIRD_PARTY_NOTICES.txt',KEEP}
        or p.lower().endswith('.md')
        or p.startswith(('.github/','.githooks/','Branding/','App/Assets.xcassets/AppIcon.appiconset/','App/Assets.xcassets/BrandMark.imageset/','App/Support/','docs/support/','CarWithin.xcodeproj/','MotoLink.xcodeproj/','App/BundledIdentity/'))
        or p in {'App/SupportViews.swift','App/SupporterDirectory.swift','Tools/SupporterDirectorySmoke.swift','android/app/src/main/res/drawable/ic_support_coffee.xml'})
def clean_brand(ref):
    p=paths(ref)
    require({x for x in p if x.lower().endswith('.md')}=={'README.md','CHANGELOG.md'},'Complete the document cleanup first; only README.md and CHANGELOG.md may remain.')
    retired={'.github/FUNDING.yml','App/SupportViews.swift','App/SupporterDirectory.swift','Tools/SupporterDirectorySmoke.swift','android/app/src/main/res/drawable/ic_support_coffee.xml'}
    require(not(p&retired) and not any(x.startswith(('App/Support/','docs/support/')) for x in p),'Retired promotional resources remain.')
    pat=r'qr\.alipay\.com|v\.douyin\.com|github\.com/xmz28/support|mailto:|支付宝|赞赏|收款码'
    r=run('git','grep','-I','-i','-l','-E',pat,ref,'--','App','android','Sources',':!*.txt',':!*.md',check=False,capture_output=True)
    require(r.returncode==1,'Promotional/contact content detected or scan failed: '+r.stdout.decode(errors='replace')[:2000])
    require(KEEP in p,'Identity directory marker missing')
    require(b'oooooohmygad/MotoLink' in blob(ref,'App/AppReleaseService.swift'),'Wrong iOS update source')
    require(b'oooooohmygad/MotoLink' in blob(ref,'android/app/src/main/java/com/example/carwithin/AndroidUpdates.kt'),'Wrong Android update source')
def verify_preserved(base,candidate):
    protected=json.loads(blob(base,MANIFEST)); b,c=paths(base),paths(candidate)
    for p in sorted(b|c):
        if preserved(p,protected) and p not in {INFO,'README.md','CHANGELOG.md'}:
            require(p in b and p in c and git('ls-tree',base,'--',p)==git('ls-tree',candidate,'--',p),'Protected path changed: '+p)
    a,z=plistlib.loads(blob(base,INFO)),plistlib.loads(blob(candidate,INFO))
    for k in ('CWReleaseVersion','CFBundleShortVersionString','CFBundleVersion','MotoLinkUpstreamVersion'):
        a.pop(k,None);z.pop(k,None)
    require(a==z,'Non-version Info.plist fields changed')
    clean_brand(candidate)
def output(**kw):
    with open(os.environ['GITHUB_OUTPUT'],'a') as f:
        for k,v in kw.items():f.write(f'{k}={v}\n')
def migration_needed(ref):
    return 'App/SupportViews.swift' in paths(ref)
def migrate():
    run('python3','Tools/motolink_cleanup.py','--apply')
    run('git','add','-u')
    run('git','add','--','ThirdParty/BigInt-LICENSE.txt','android/THIRD_PARTY_NOTICES.txt')
    run('python3','Tools/verify_public.py','--index')
    run('python3','Tools/verify_motolink.py')
def prepare():
    base=git('rev-parse','HEAD')
    run('python3','Tools/verify_motolink.py')
    run('python3','Tools/verify_public.py','--history',base)
    run('git','config','user.name','github-actions[bot]')
    run('git','config','user.email','41898282+github-actions[bot]@users.noreply.github.com')
    run('git','config','core.hooksPath','/dev/null')
    if migration_needed(base):
        migrate()
        run('git','commit','-m','Consolidate documents and remove retired promotional resources')
    cleanbase=git('rev-parse','HEAD');clean_brand(cleanbase)
    tag=os.environ['UPSTREAM_TAG'];require(tag.startswith('v'),'Invalid tag')
    v=tag[1:];new=version(v)
    info=plistlib.loads(blob(cleanbase,INFO));old=version(info['MotoLinkUpstreamVersion'])
    require(new>=old,'Older upstream release; stop')
    run('git','fetch','--no-tags',UPSTREAM,'refs/tags/'+tag)
    upstream=git('rev-parse','FETCH_HEAD^{commit}')
    run('python3','Tools/verify_public.py','--history',upstream)
    run('python3','Tools/verify_public.py','--tree',upstream)
    if new==old:
        require(run('git','merge-base','--is-ancestor',upstream,cleanbase,check=False).returncode==0,'Upstream tag moved')
        candidate=cleanbase
        import urllib.request, urllib.error
        try:
            req=urllib.request.Request('https://api.github.com/repos/'+REPO+'/releases/tags/'+release_tag(info),headers={'User-Agent':'MotoLink-Automation'})
            with urllib.request.urlopen(req,timeout=30) as response:existing=json.load(response)
            if not existing.get('draft',False):
                require(cleanbase==base,'Already published: increment version before publishing cleanup')
                output(ready='false');print('Already published');return
        except urllib.error.HTTPError as e:
            if e.code!=404:raise
    else:
        require(run('git','merge-base','--is-ancestor',upstream,cleanbase,check=False).returncode!=0,'Inconsistent upstream baseline')
        protected=json.loads(blob(cleanbase,MANIFEST));b=paths(cleanbase)
        r=run('git','merge','--no-ff','--no-commit',upstream,check=False)
        if r.returncode:require(bool(git('diff','--name-only','--diff-filter=U')),'Merge failed')
        indexed=set(git('ls-files','-z').split('\0'))-{''}
        changed=set(git('diff','--name-only','-z',cleanbase).split('\0'))-{''}
        changed|=set(git('diff','--cached','--name-only','-z',cleanbase).split('\0'))-{''}
        skipped=sorted(p for p in (b|indexed)&changed if preserved(p,protected))
        require(not any(p not in b and p.lower().endswith('.md') and re.search(r'licen[sc]e|notice|copyright',p,re.I) for p in skipped),'New legal notice needs review')
        for p in skipped:
            if p in b:run('git','restore','--source='+cleanbase,'--staged','--worktree','--',p)
            else:run('git','rm','-f','--ignore-unmatch','--',p)
        require(not git('diff','--name-only','--diff-filter=U'),'Unresolved merge conflicts; main unchanged')
        major,minor,_=version(info['CFBundleShortVersionString']);local=f'{major}.{minor+1}.0'
        info.update(CWReleaseVersion=local,CFBundleShortVersionString=local,CFBundleVersion='1',MotoLinkUpstreamVersion=v)
        Path(INFO).write_bytes(plistlib.dumps(info,sort_keys=False))
        ch=Path('CHANGELOG.md');s=ch.read_text();i=s.index('\n## [')
        n=f'\n## [{local}] — Build 1\n\n- 自动同步正式上游基线 {v} ({upstream})。\n- 保留定制资源及源码；跳过 {len(skipped)} 个受保护路径。\n- 自动编译及回归检查通过后发布；未经真机验证。\n\n'
        ch.write_text(s[:i]+n+s[i:])
        rd=Path('README.md');rd.write_text(re.sub(r'\*\*\d+\.\d+\.\d+ Build \d+\*\*',f'**{local} Build 1**',rd.read_text(),count=1))
        run('git','add','--',INFO,'CHANGELOG.md','README.md')
        run('python3','Tools/verify_public.py','--index')
        run('git','commit','-m',f'Sync stable upstream {v}; preserve MotoLink customizations')
        candidate=git('rev-parse','HEAD')
    verify_preserved(cleanbase,candidate)
    run('python3','Tools/verify_public.py','--history',candidate)
    run('git','update-ref',REF,candidate)
    run('git','bundle','create',str(Path(os.environ['RUNNER_TEMP'])/'motolink-candidate.bundle'),REF)
    output(ready='true',base=base,cleanbase=cleanbase,candidate=candidate,upstream=upstream,version=info['CFBundleShortVersionString'],build=info['CFBundleVersion'])
def publish():
    base,cleanbase,candidate,upstream=[os.environ[x] for x in ('BASE','CLEANBASE','CANDIDATE','UPSTREAM')]
    for x in (base,cleanbase,candidate,upstream):require(re.fullmatch('[0-9a-f]{40}',x),'Invalid commit')
    require(git('rev-parse','HEAD')==base,'Wrong trusted checkout')
    temp=Path(os.environ['RUNNER_TEMP'])/'motolink-candidate'
    bundles=list(temp.rglob('motolink-candidate.bundle'));require(len(bundles)==1,'Candidate bundle missing')
    run('git','fetch',str(bundles[0]),REF+':refs/remotes/candidate/main')
    require(git('rev-parse','refs/remotes/candidate/main')==candidate,'Candidate mismatch')
    for x in (base,cleanbase,upstream):require(run('git','merge-base','--is-ancestor',x,candidate,check=False).returncode==0,'Invalid ancestry')
    if migration_needed(base):
        require(git('show','-s','--format=%P',cleanbase)==base,'Unexpected migration ancestry')
        migrate()
        require(git('write-tree')==git('rev-parse',cleanbase+'^{tree}'),'Migration tree mismatch')
    else:require(cleanbase==base,'Unexpected cleaned baseline')
    verify_preserved(cleanbase,candidate)
    run('python3','Tools/verify_public.py','--history',candidate)
    run('python3','Tools/verify_public.py','--tree',candidate)
    info=plistlib.loads(blob(candidate,INFO));v=info['CFBundleShortVersionString'];b=info['CFBundleVersion'];version(v)
    require(v==os.environ['VERSION'] and b==os.environ['BUILD'] and re.fullmatch('[1-9][0-9]*',b),'Release metadata mismatch')
    tag=release_tag(info);name=f'MotoLink-{v}-build{b}-unsigned.ipa';ipas=list(temp.rglob(name));require(len(ipas)==1,'IPA missing or duplicated');ipa=ipas[0]
    run('python3','Tools/verify_public.py','--ipa',str(ipa))
    with tempfile.TemporaryDirectory() as d:
        notes=Path(d)/'notes.txt';notes.write_text(f'MotoLink {v} Build {b}\n已同步正式上游基线 {info["MotoLinkUpstreamVersion"]}；保留定制功能。自动回归及构建通过，未进行真机验证。公开 IPA 不含本地认证材料。\n')
        manifest=Path(d)/'ios-update.json';run('python3','Tools/make_ios_update.py',str(ipa),'--notes',str(notes),'--output',str(manifest))
        m=json.loads(manifest.read_text());require(m['version']==v and m['build']==int(b) and m['releaseTag']==tag,'IPA metadata mismatch')
        require(git('ls-remote','origin','refs/heads/main').split()[0]==base,'main advanced; retry')
        r=run('gh','release','view',tag,'--repo',REPO,'--json','isDraft,targetCommitish',check=False,capture_output=True)
        if r.returncode==0:
            meta=json.loads(r.stdout);require(meta['isDraft'] and meta['targetCommitish']==candidate,'Release exists or targets another commit')
        run('git','push','--atomic','origin',candidate+':refs/heads/main',upstream+':refs/heads/upstream-sync')
        if r.returncode!=0:run('gh','release','create',tag,'--repo',REPO,'--target',candidate,'--draft','--title',f'MotoLink {v} Build {b}','--notes-file',str(notes))
        run('gh','release','upload',tag,str(ipa),str(manifest),'--repo',REPO,'--clobber')
        run('gh','release','edit',tag,'--repo',REPO,'--draft=false','--latest')
if __name__=='__main__':
    require(os.environ.get('GITHUB_REPOSITORY')==REPO,'Wrong repository')
    require(len(sys.argv)==2 and sys.argv[1] in ('prepare','publish'),'Usage: prepare|publish')
    globals()[sys.argv[1]]()
