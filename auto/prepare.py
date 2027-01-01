#!/usr/bin/python3 -I
"""Fedora の kernel SRPM から daisy19 カーネルの SOURCES と SPECS を作る。ビルドはしない。
使い方: prepare.py <SRPM> <Omni の設定の dir> <書き出し先 (新規)> [回数]
パッチが当たらない・spec の想定箇所が違うときは、何も推測せずに止まる (exit 2)。"""
import sys,re,os,subprocess as sp,glob,time,shutil,tempfile
B=os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
srpm,omni,out=sys.argv[1:4]; n=int(sys.argv[4]) if len(sys.argv)>4 else 1
made=False
def stop(m):
    print('要対応:',m)
    if made: shutil.rmtree(out)
    sys.exit(2)
def run(*a,**k): return sp.run(a,stdout=sp.PIPE,stderr=sp.STDOUT,**k)
if os.path.exists(out): stop(out+' がすでにある')
r=run('rpmkeys','-K','-v',srpm); t=r.stdout.decode()
fp=re.search(r'(?i)OpenPGP.*fingerprint: ([0-9a-f]+): OK',t)
own=sp.run(['rpm','-q','gpg-pubkey','--qf','%{version} %{summary}\n'],capture_output=True,text=True).stdout
own=[x for x in own.splitlines() if fp and fp[1].endswith(x.split()[0]) and re.search(r'<fedora-\d+-primary@fedoraproject\.org>',x)]
if r.returncode or not own: stop('SRPM の署名が Fedora の鍵のものと確認できない\n'+t)
S=out+'/SOURCES'; os.makedirs(S); made=True; os.makedirs(out+'/SPECS')
for d in('BUILD','RPMS','SRPMS'): os.makedirs(out+'/'+d)
p=sp.Popen(['rpm2cpio',srpm],stdout=sp.PIPE); c=run('cpio','-idm','--quiet','--no-absolute-filenames',stdin=p.stdout,cwd=S)
if c.returncode or p.wait(): stop('SRPM を展開できない')
spec=open(S+'/kernel.spec').read(); os.remove(S+'/kernel.spec')
g=lambda k:re.search(r'^%define '+k+r' (\S+)$',spec,re.M)[1]
ver,pv,rel=g('specversion'),g('patchversion'),g('pkgrelease')
if not re.fullmatch(r'\d+',rel) or g('tarfile_release')!=ver: stop('版の形が想定と違う %s %s'%(ver,rel))
if pv!='7.3': stop('Linux %s に移った。Omni の変更と当方のパッチを載せ直す必要がある'%pv)
# --- パッチを 1 つにまとめる (触るファイルだけを取り出して当てる)
rp=S+'/patch-%s-redhat.patch'%pv; w=tempfile.mkdtemp(dir=out); tmp=w+'/omni.patch'
open(tmp,'wb').write(sp.run(['zstd','-dc',B+'/omni-on-7.3.11.patch.zst'],stdout=sp.PIPE,check=True).stdout)
ps=[('Fedora',rp),('Omni',tmp)]+[(os.path.basename(f),f) for f in sorted(glob.glob(B+'/patches/*/*.patch'))]
files=set()
for _,f in ps: files|=set(re.findall(r'^(?:---|\+\+\+) [ab]/(\S+)',open(f,errors='replace').read(),re.M))|set(re.findall(r'^diff --git a/(\S+) b/',open(f,errors='replace').read(),re.M))
top='linux-'+ver; lst=w+'/list'; open(lst,'w').write(''.join(top+'/'+f+'\n' for f in sorted(files)))
sp.run(['tar','-xJf',S+'/'+top+'.tar.xz','-C',w,'-T',lst],stderr=sp.DEVNULL); T=w+'/'+top   # 新しく作られるファイルは無くてよい
if not os.path.isdir(T): stop('linux の tar を展開できない')
env={'PATH':'/usr/bin','HOME':w,'GIT_CONFIG_NOSYSTEM':'1','GIT_CEILING_DIRECTORIES':w}
git=lambda *a:run('git','-c','user.name=Minori Ikeda','-c','user.email=ikeda@stradi-inc.com','-c','core.autocrlf=false',*a,cwd=T,env=env)
git('init','-q'); git('add','-Af'); git('commit','-qm','base'); skipped=[]
for name,f in ps:
    f=os.path.realpath(f); a=git('apply','--index','--whitespace=nowarn',f)
    if a.returncode:
        if name not in('Fedora','Omni') and git('apply','-R','--check',f).returncode==0: skipped.append(name); continue
        stop('%s が %s に当たらない\n%s'%(name,ver,a.stdout.decode()[:1500]))
if git('diff','--quiet').returncode: stop('作業ツリーとインデックスが違う')
d=sp.run(['git','diff','--cached','--binary','--no-renames','--no-color'],cwd=T,env=env,stdout=sp.PIPE,check=True).stdout; open(rp,'wb').write(d)
# まとめた 1 つを元のソースに当て、同じ結果になるか確かめる
tree=git('write-tree').stdout.strip(); git('reset','-q','--hard'); a=git('apply','--index','--whitespace=nowarn',os.path.realpath(rp))
if a.returncode or git('write-tree').stdout.strip()!=tree: stop('まとめたパッチの結果が一致しない')
# --- 設定
m=run('/usr/bin/python3','-I',B+'/merge-config.py',omni,S,w); mc=sorted(glob.glob(w+'/kernel-*.config'))
if m.returncode or len(mc)<30: stop('設定を足せない '+m.stdout.decode()[-300:])
for f in mc: shutil.copy(f,S)
extra=[l for l in open(B+'/auto/kernel-local') if l.startswith('CONFIG_')]; open(S+'/kernel-local','a').writelines(extra)
# --- spec
new='%d.daisy19.%d'%(int(rel)+1,n)
def sub(a,b):
    global spec
    if spec.count(a)!=1: stop('spec の想定箇所が %d 個: %s'%(spec.count(a),a.strip()))
    spec=spec.replace(a,b)
sub('\n# define buildid .local\n','\n%%define buildid .daisy19.%d\n'%n)
sub('\n%%define pkgrelease %s\n'%rel,'\n%%define pkgrelease %s\n'%new)
sub('\n%%define specrelease %s%%{?buildid}%%{?dist}\n'%rel,'\n%%define specrelease %d%%{?buildid}%%{?dist}\n'%(int(rel)+1))
D="%if !%{with_debuginfo}\n    sed -i 's/^\\(CONFIG_DEBUG_INFO"
sub(D,D.replace('%if !%{with_debuginfo}','# daisy19: keep DWARF/BTF in the build; only the debuginfo packages are skipped\n%if 0'))
sub('INSTALL_MOD_PATH=$RPM_BUILD_ROOT %{?_smp_mflags} modules_install','INSTALL_MOD_PATH=$RPM_BUILD_ROOT INSTALL_MOD_STRIP=1 %{?_smp_mflags} modules_install')
log=open(B+'/auto/changelog.txt').read().strip()
sub('\n%changelog\n','\n%%changelog\n* %s Minori Ikeda <ikeda@stradi-inc.com> [%s-%s]\n- Unofficial build for Orange Pi RV2 (SpacemiT K1), based on Fedora %s-%s\n%s\n\n'%(time.strftime('%a %b %d %Y',time.localtime()),ver,new,ver,rel,log))
open(out+'/SPECS/kernel.spec','w').write(spec); shutil.rmtree(w)
print('準備完了 %s-%s.fc45 (元 %s-%s) パッチ %d 件'%(ver,new,ver,rel,len(ps)-len(skipped)), '本家に入っていて省いたもの: '+', '.join(skipped) if skipped else '')
