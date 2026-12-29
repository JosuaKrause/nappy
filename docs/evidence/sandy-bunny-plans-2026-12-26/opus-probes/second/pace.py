# added lines in src and tests on main since 2026-12-12, comments and blanks left out; and the share of comments in the tree
import subprocess,re,collections,glob
out=subprocess.run(['git','log','--first-parent','--since=2026-12-12','--no-renames','-p','--unified=0','--format=@@@%ad','--date=short','--','src/*.gd','tests/*.gd'],capture_output=True,text=True,errors='replace').stdout
c=collections.Counter();f=''
for l in out.split('\n'):
    if l.startswith('+++ '):f='src' if '/src/' in l else 'tests'
    elif l.startswith('+') or l.startswith('-') and not l.startswith('---'):
        s=l[1:].strip();k='code' if s and not s.startswith('#') else 'comment or blank'
        c[f,l[0],k]+=1
for k,v in sorted(c.items()):print(k,v)
for d in('src','tests'):
    a=b=0
    for p in glob.glob(d+'/**/*.gd',recursive=True):
        for l in open(p):
            a+=1;s=l.strip();b+=bool(s) and not s.startswith('#')
    print(d,'lines',a,'code',b)
