"""Prints what Path of Exile 2 says about every skill and support of docs/skills_of_poe2.md: texts and numbers.
Run: python3 tools/poe_facts.py <folder with skill_gems.json and skills.json> > .godot/poe_facts.txt
The data is a copy of https://repoe-fork.github.io/poe2/ on the owner's PC (Data/Personal/poe2/data). Never put it into git."""
import json, re, os, sys
DATA = sys.argv[1]
g=json.load(open(os.path.join(DATA,'skill_gems.json'))); s=json.load(open(os.path.join(DATA,'skills.json')))
plan=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','docs','skills_of_poe2.md')).read()
clean=lambda t: re.sub(r'\[([^\]|]*)\|([^\]]*)\]',r'\2',t).replace('[','').replace(']','').replace('\n',' / ')
by={}
for k,v in g.items(): by.setdefault(v['base_item']['display_name'].strip(),[]).append(v)
def nums(sk,lv):
    out=[]
    for st in sk['stat_sets'][:4]:
        t=dict((st.get('static') or {}).get('stat_text') or {}); pl=st.get('per_level') or {}
        L=pl.get(str(lv)) or {}
        t.update(L.get('stat_text') or {})
        extra={k:v for k,v in L.items() if k not in('stat_text','stats','tooltip_order')}
        out.append(str(st.get('label') or '')+': '+'; '.join(dict.fromkeys(clean(x) for x in t.values() if x))+(' '+json.dumps(extra) if extra else ''))
    return out
def show(v,lv):
    r=[]
    for n in v['grants_skills'][:3]:
        if n not in s: continue
        k=s[n]; a=k.get('active_skill') or {}
        st={x:y for x,y in (k.get('static') or {}).items() if x not in('stat_text','stats','tooltip_order')}
        pl={x:y for x,y in ((k.get('per_level') or {}).get(str(lv)) or {}).items() if x not in('stat_text','stats')}
        if a.get('description'): r.append('   '+clean(a['description']))
        r.append('   static %s level%s %s cast %s'%(json.dumps(st),lv,json.dumps(pl),k.get('cast_time')))
        r+=['   - '+x for x in nums(k,lv)]
    return r
sec=None; done={}; out=[]
order=[]
for l in plan.split('\n'):
    if l.startswith('## '): out.append('\n# '+l[3:])
    elif l.startswith('### '):
        n=l[4:].split(' (')[0]; v=by.get(n); out.append('\n## '+n+('' if v else '   NOT FOUND'))
        if v: out.append('   made for: %s, from gem level %s'%(v[0]['crafting_types'],v[0]['crafting_level'])); out+=show(v[0],10)
    elif l.startswith('- '):
        n=l[2:].split(':')[0]
        if n not in done: done[n]=1; order.append(n)
out.append('\n\n# SUPPORTS')
for n in order:
    key=re.sub(r'[^A-Za-z]','',n)   # the ids keep the names of the list, some gems have another name today
    ids=[k for k in g if re.fullmatch('SupportGem'+key+'(Two|Three|Four|Five)?',k.split('/')[-1])]
    hits=[g[k]['base_item']['display_name'].strip() for k in ids] or [x for x in by if re.fullmatch(re.escape(n.replace('Lighting','Lightning'))+r'( I+| IV| V)?',x)]
    out.append('\n## '+n+('' if hits else '   NOT FOUND'))
    for x in sorted(hits,key=lambda z:(len(z),z)):
        v=by[x][0]; out.append(' %s: %s'%(x,clean(v['support_text'] or ''))); out+=show(v,1)
print('\n'.join(out))
