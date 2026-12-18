#!/usr/bin/env python3
"""Assemble xingyi-link/xl.ps1 from src/xl.head.ps1 + src/xl.cs + src/viewer.html.   python3 xingyi-link/build.py
(Only xl.ps1 is needed at run time; src/ is for editing.)"""
import os, re
here = os.path.dirname(os.path.abspath(__file__))
rd = lambda p: open(os.path.join(here, p), encoding='utf-8').read()
head, cs, html = rd('src/xl.head.ps1'), rd('src/xl.cs'), rd('src/viewer.html')
for name, body in (('cs', cs), ('html', html)):
    assert not re.search(r"^'@", body, re.M), name + ' contains a line starting with \'@'
out = head.replace('<<CS>>', cs.rstrip('\n')).replace('<<HTML>>', html.rstrip('\n'))
assert '<<CS>>' not in out and '<<HTML>>' not in out
open(os.path.join(here, 'xl.ps1'), 'w', encoding='utf-8', newline='\n').write(out)
print('xl.ps1', len(out.encode('utf-8')), 'bytes')
