#!/usr/bin/python3 -I
"""Omni の設定に、Fedora 側だけにある項目を足して rpm/SOURCES に書く。
使い方: merge-config.py <Omni の SRPM の展開先> <Fedora の SRPM の展開先> <書き出し先>"""
import re,glob,os,sys
o_dir,f_dir,out=sys.argv[1:]
def rd(f): return {m[1]:l for l in open(f) for m in [re.match(r'(?:# )?(CONFIG_\w+)(=| is not set)',l)] if m}
n=0
for o in sorted(glob.glob(o_dir+'/kernel-*.config')):
    b=os.path.basename(o); a=rd(o); f=rd(f_dir+'/'+b)
    open(out+'/'+b,'w').write(open(o).read().rstrip('\n')+'\n'+''.join(f[k] for k in f if k not in a)); n+=1
print(n,'個を書いた')
