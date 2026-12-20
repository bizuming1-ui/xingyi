#!/usr/bin/env python3
"""Differential test: the ORIGINAL C# `Xy65.Office.Check` (extracted verbatim from Start-Xingyi.ps1) versus xy-core.

  python3 xy-core/diff_test.py [--ps1 Start-Xingyi.ps1] [--core xy-core/target/release/xy-core] [--mutations 6000] [--seeds 1,2,3]

Needs: pwsh 7.4+ (any OS), python3, a built xy-core.  Exit code 0 = no mismatch.
Rule being proven: whenever xy-core gives a verdict (why, info), it is EXACTLY the C# verdict. "Declined" files are the ones
xy-core refuses to judge (the launcher then runs the C# check), so they can never produce a wrong answer.
A valid, ordinary Office file must never be declined (checked below)."""
import os, random, struct, zipfile, io, sys, shutil, subprocess, tempfile, argparse, collections, re, warnings
warnings.simplefilter('ignore')

def generate(out, N_MUT, seed):
    shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
    rnd = random.Random(seed)
    HDR = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
    CT = HDR + '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="xml" ContentType="application/xml"/></Types>'
    def docx(paras=5, pre=''):
        body = ''.join(f'<w:p><w:r><w:t>段落 {i} hello</w:t></w:r></w:p>' for i in range(paras))
        return {'[Content_Types].xml': CT, '_rels/.rels': HDR + '<Relationships/>', 'word/document.xml': pre + HDR + f'<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>{body}</w:body></w:document>'}
    def pptx(slides=3, root='p:presentation'):
        d = {'[Content_Types].xml': CT, 'ppt/presentation.xml': HDR + f'<{root} xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"></{root}>'}
        for i in range(slides): d[f'ppt/slides/slide{i+1}.xml'] = HDR + '<p:sld xmlns:p="x"></p:sld>'
        d['ppt/slides/_rels/slide1.xml.rels'] = HDR + '<Relationships/>'; d['ppt/slideLayouts/slideLayout1.xml'] = HDR + '<p:sldLayout xmlns:p="x"/>'
        return d
    def xlsx(sheets=2):
        sh = ''.join(f'<sheet name="S{i}" sheetId="{i}" r:id="rId{i}"/>' for i in range(sheets))
        return {'[Content_Types].xml': CT, 'xl/workbook.xml': HDR + f'<workbook xmlns="x" xmlns:r="y"><sheets>{sh}</sheets></workbook>'}
    def pack(parts, method=zipfile.ZIP_DEFLATED, level=6, comment=b''):
        b = io.BytesIO()
        with zipfile.ZipFile(b, 'w', method, compresslevel=level if method == zipfile.ZIP_DEFLATED else None) as z:
            z.comment = comment
            for k, v in parts.items():
                zi = zipfile.ZipInfo(k, (2020, 1, 1, 0, 0, 0)); zi.compress_type = method
                z.writestr(zi, v if isinstance(v, bytes) else v.encode('utf-8'))
        return b.getvalue()
    files = {}
    def add(name, data): files[name] = data
    big = bytes(rnd.getrandbits(8) for _ in range(300000))
    text = ('lorem ipsum dolor sit amet ' * 40000).encode()
    # --- valid ones
    for ext, mk in (('docx', docx), ('pptx', pptx), ('xlsx', xlsx)):
        for m, lvl, tag in ((zipfile.ZIP_DEFLATED, 6, 'def'), (zipfile.ZIP_DEFLATED, 1, 'fast'), (zipfile.ZIP_DEFLATED, 9, 'best'), (zipfile.ZIP_STORED, 0, 'stored')):
            add(f'ok_{tag}.{ext}', pack(mk(), m, lvl))
        p = mk(); p['media/image1.png'] = big; p['docProps/big.txt'] = text; add(f'ok_big.{ext}', pack(p)); add(f'ok_big_stored.{ext}', pack(p, zipfile.ZIP_STORED))
        p = mk(); [p.__setitem__(f'media/f{i}.bin', os.urandom(rnd.randint(0, 3000))) for i in range(60)]; add(f'ok_many.{ext}', pack(p))
        p = mk(); p['empty/'] = b''; p['empty.xml'] = b''; add(f'ok_dirs.{ext}', pack(p))
        add(f'ok_comment.{ext}', pack(mk(), comment=b'hello comment PK\x05\x06 fake'))
    for e in ('docm', 'dotx', 'pptm', 'potx', 'ppsx', 'xlsm', 'xltx'):
        add(f'ok_other.{e}', pack({'docm': docx, 'dotx': docx, 'pptm': pptx, 'potx': pptx, 'ppsx': pptx, 'xlsm': xlsx, 'xltx': xlsx}[e]()))
    add('ok_docx_many_paras.docx', pack(docx(3000)))
    add('ok_docx_noparas.docx', pack({'[Content_Types].xml': CT, 'word/document.xml': HDR + '<w:document xmlns:w="x"><w:body/></w:document>'}))
    add('ok_docx_bom.docx', pack({'[Content_Types].xml': '\ufeff' + CT, 'word/document.xml': '\ufeff' + docx()['word/document.xml']}))
    add('ok_docx_ws.docx', pack({'[Content_Types].xml': CT + '\n\r\t \u00a0', 'word/document.xml': '\u3000\u2003' + docx()['word/document.xml'] + '\x1c\x1d'}))
    add('ok_docx_prefix.docx', pack({'[Content_Types].xml': CT, 'word/document.xml': HDR + '<w:document xmlns:w="x"><w:body><w:p w:x="1"/><w:p ></w:p></w:body></w:document>'}))
    # --- semantically wrong
    add('bad_empty.docx', b''); add('bad_1byte.pptx', b'P'); add('bad_3bytes.xlsx', b'PK\x03'); add('bad_text.docx', 'just text, not a package at all'.encode()); add('bad_ole.docx', b'\xd0\xcf\x11\xe0' + b'\0' * 600)
    add('bad_pkonly.xlsx', b'PK\x03\x04' + b'\0' * 100); add('bad_emptyzip.docx', b'PK\x05\x06' + b'\0' * 18)
    d = docx(); del d['[Content_Types].xml']; add('bad_noct.docx', pack(d))
    d = docx(); del d['word/document.xml']; add('bad_nomain.docx', pack(d)); d = pptx(); del d['ppt/presentation.xml']; add('bad_nomain.pptx', pack(d)); d = xlsx(); del d['xl/workbook.xml']; add('bad_nomain.xlsx', pack(d))
    d = docx(); d['word/document.xml'] = d['word/document.xml'][:-30]; add('bad_xml_cut.docx', pack(d))
    d = docx(); d['word/document.xml'] = d['word/document.xml'] + '<tail'; add('bad_xml_tail.docx', pack(d))
    d = docx(); d['word/document.xml'] = HDR + '<w:other></w:other>'; add('bad_root.docx', pack(d))
    d = docx(); d['word/document.xml'] = '<a/>'; add('bad_xml_short.docx', pack(d))
    d = docx(); d['[Content_Types].xml'] = CT[:-5]; add('bad_ct_cut.docx', pack(d))
    d = docx(); d['word/document.xml'] = HDR + '<document></document>'; add('ok_root_noprefix.docx', pack(d))
    d = docx(); d['word/document.xml'] = HDR + '<a:b:document></a:b:document>'; add('bad_root_2colon.docx', pack(d))
    d = docx(); d['word/document.xml'] = '<w:document>< /w:document>'; add('bad_xml_weird.docx', pack(d))
    d = docx(); d['word/document.xml'] = '\xe9' * 3 + HDR + '<w:document></w:document>'; add('bad_xml_junk_start.docx', pack(d))
    d = docx(); d['word/document.xml'] = ('<w:document></w:document>').encode('utf-16'); add('utf16_main.docx', pack(d))
    d = docx(); d['word/document.xml'] = b'\xff\xfe\xfd<w:document></w:document>'; add('bad_utf8_main.docx', pack(d))
    d = pptx(0); add('ok_pptx_noslides.pptx', pack(d))
    d = pptx(); d['ppt/slides/slideX.xml'] = '<a/>'; d['ppt/slides/slide9.xml.bak'] = '<a/>'; add('ok_pptx_names.pptx', pack(d))
    # a stale duplicate entry (last one wins in the C# reader)
    b = io.BytesIO()
    with zipfile.ZipFile(b, 'w', zipfile.ZIP_DEFLATED) as z:
        import warnings; warnings.simplefilter('ignore')
        z.writestr('[Content_Types].xml', CT); z.writestr('word/document.xml', 'broken'); z.writestr('word/document.xml', docx()['word/document.xml'])
    add('dup_entries.docx', b.getvalue())
    # zip64 / odd methods / encrypted-looking
    b = io.BytesIO()
    with zipfile.ZipFile(b, 'w', zipfile.ZIP_DEFLATED) as z:
        zi = zipfile.ZipInfo('[Content_Types].xml'); zi.compress_type = zipfile.ZIP_DEFLATED; z.writestr(zi, CT, compress_type=zipfile.ZIP_DEFLATED)
        with z.open('word/document.xml', 'w', force_zip64=True) as f: f.write(docx()['word/document.xml'].encode())
    add('zip64_entry.docx', b.getvalue())
    for m, nm in ((zipfile.ZIP_BZIP2, 'bz2'), (zipfile.ZIP_LZMA, 'lzma')):
        add(f'method_{nm}.docx', pack(docx(), m))
    # prepended junk (self-extracting style)
    add('prefixed.docx', b'JUNKJUNK' + pack(docx())); add('trailing.docx', pack(docx()) + b'\0\0\0\0\0')
    # --- mutations of valid files
    base = [(n, d) for n, d in files.items() if n.startswith('ok_') and len(d) < 400000]
    def mutate(d, kind):
        d = bytearray(d); n = len(d)
        if kind == 'trunc': return bytes(d[:rnd.randrange(0, n)])
        if kind == 'flip': 
            for _ in range(rnd.choice((1, 1, 1, 2, 4))): d[rnd.randrange(0, n)] ^= 1 << rnd.randrange(8)
            return bytes(d)
        if kind == 'byte':
            for _ in range(rnd.choice((1, 2, 8))): d[rnd.randrange(0, n)] = rnd.randrange(256)
            return bytes(d)
        if kind == 'zero':
            a = rnd.randrange(0, n); return bytes(d[:a] + bytes(min(rnd.randrange(1, 64), n - a)) + d[a + 64:]) if False else bytes(d[:a]) + bytes(min(rnd.randrange(1, 64), n - a)) + bytes(d[a + min(rnd.randrange(1, 64), n - a):])
        if kind == 'del':
            a = rnd.randrange(0, n); k = rnd.randrange(1, 40); return bytes(d[:a] + d[a + k:])
        if kind == 'ins':
            a = rnd.randrange(0, n); return bytes(d[:a]) + os.urandom(rnd.randrange(1, 40)) + bytes(d[a:])
        if kind == 'tailcut':  # lose the end (EOCD) only
            return bytes(d[:n - rnd.randrange(1, min(n, 80))])
        if kind == 'hdr':  # damage near the end (central directory / EOCD fields)
            for _ in range(rnd.choice((1, 2, 3))): d[n - rnd.randrange(1, min(n, 140))] = rnd.randrange(256)
            return bytes(d)
        if kind == 'head':  # damage near the start (first local headers / first data)
            for _ in range(rnd.choice((1, 2, 3))): d[rnd.randrange(0, min(n, 120))] = rnd.randrange(256)
            return bytes(d)
    kinds = ['trunc', 'flip', 'byte', 'zero', 'del', 'ins', 'tailcut', 'hdr', 'head']
    for i in range(N_MUT):
        n, d = rnd.choice(base); k = kinds[i % len(kinds)]
        add(f'mut{i:05d}_{k}.{n.rsplit(".",1)[1]}', mutate(d, k))
    for n, d in files.items(): open(os.path.join(out, n), 'wb').write(d)
    return sorted(os.path.join(os.path.abspath(out), n) for n in files)

CS_RUNNER = r"""
param([string]$Cs, [string]$List)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition ([IO.File]::ReadAllText($Cs)) -ReferencedAssemblies System.IO.Compression,System.Collections,System.Linq,System.Runtime,System.Text.Encoding.Extensions,System.IO.Compression.ZipFile
$sw = [IO.StreamWriter]::new([Console]::OpenStandardOutput(), [Text.UTF8Encoding]::new($false)); $sw.NewLine = "`n"
foreach ($p in [IO.File]::ReadAllLines($List)) { if (-not $p) { continue }
  $info = ''; $why = [Xy65.Office]::Check($p, [ref]$info)
  $sw.WriteLine("$p`tV`t" + $why.Replace("`n", '<LF>').Replace("`r", '<CR>') + "`t$info") }
$sw.Flush()
"""

def extract_office(ps1):
    s = open(ps1, encoding='utf-8').read()
    a = s.index('public static class Office'); b = s.index('66.0 pump (runs on a slave'); b = s.rindex('\n', 0, b)
    return ('using System; using System.IO; using System.IO.Compression; using System.Collections.Generic; using System.Text;\n'
            'namespace Xy65 {\n' + s[a:b] + '\n}\n')

def main():
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser()
    ap.add_argument('--ps1', default=os.path.join(here, '..', 'Start-Xingyi.ps1'))
    ap.add_argument('--core', default=os.path.join(here, 'target', 'release', 'xy-core' + ('.exe' if os.name == 'nt' else '')))
    ap.add_argument('--mutations', type=int, default=6000); ap.add_argument('--seeds', default='1,2,3')
    ap.add_argument('--pwsh', default='pwsh')
    a = ap.parse_args()
    tmp = tempfile.mkdtemp(prefix='xydiff-'); total = agree = declined = 0; bad = []; okdecl = []; mix = collections.Counter()
    cs_path = os.path.join(tmp, 'Office.cs'); open(cs_path, 'w', encoding='utf-8').write(extract_office(a.ps1))
    run_path = os.path.join(tmp, 'run.ps1'); open(run_path, 'w', encoding='utf-8').write(CS_RUNNER)
    for seed in [int(x) for x in a.seeds.split(',')]:
        corpus = os.path.join(tmp, f'c{seed}'); files = generate(corpus, a.mutations, seed)
        lst = os.path.join(tmp, f'l{seed}.txt'); open(lst, 'w', encoding='utf-8').write('\n'.join(files) + '\n')
        cs = subprocess.run([a.pwsh, '-NoProfile', '-File', run_path, cs_path, lst], capture_output=True, text=True, encoding='utf-8', check=True).stdout
        rs = subprocess.run([a.core, 'office-batch', lst], capture_output=True, text=True, encoding='utf-8', check=True).stdout
        ref = {}
        for l in cs.split('\n'):
            p = l.split('\t')
            if len(p) >= 4: ref[p[0]] = (p[2], p[3])
        for l in rs.split('\n'):
            p = l.split('\t')
            if len(p) < 3 or p[0] not in ref: continue
            total += 1
            if p[1] == 'D':
                declined += 1
                if os.path.basename(p[0]).startswith('ok_') and 'comment' not in p[0]: okdecl.append(p[0])
                continue
            got = (p[2], p[3] if len(p) > 3 else '')
            if got == ref[p[0]]: agree += 1; mix[got[0] or 'OK'] += 1
            else: bad.append((p[0], ref[p[0]], got))
        shutil.rmtree(corpus, ignore_errors=True)
    shutil.rmtree(tmp, ignore_errors=True)
    print(f'files={total}  xy-core verdicts identical to C#={agree}  declined (C# decides)={declined}  MISMATCH={len(bad)}')
    for k, n in mix.most_common(8): print(f'   {n:6d}  {k[:60]}')
    for b in bad[:20]: print('MISMATCH', b)
    if okdecl: print('ordinary valid files were declined:', okdecl[:5])
    sys.exit(1 if bad or okdecl or agree == 0 else 0)

if __name__ == '__main__':
    main()
