"""Prepare a clean, isolated Vue CLI project, without server code or credentials."""
import json, pathlib, shutil, sys
from PIL import Image, ImageOps
P = pathlib.Path
role = sys.argv[1]
assert role in ('uniapp-qiqi','boyfriend-app')
here = P(__file__).resolve().parent
src = here.parent / role
dest = P.cwd() / ('src-' + role)
if dest.exists():
    assert dest.is_dir() and dest.resolve().parent == P.cwd().resolve() and not dest.is_symlink()
    shutil.rmtree(dest)
dest.mkdir()
for name in ['main.js','App.vue','pages.json','manifest.json']:
    shutil.copyfile(src / name, dest / name)
for name in ['pages','common','static','components']:
    if not (src/name).is_dir():
        continue
    shutil.copytree(src / name,dest / name)
manifest = json.loads((dest/'manifest.json').read_text(encoding='utf-8'))
manifest['h5'] = {'title':manifest['name'],'router':{'mode':'hash','base':'/'},'template':'public/index.html'}
manifest['uniStatistics'] = {'enable':False}
manifest['vueVersion']='2'
(dest/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False),encoding='utf-8')
for jpg in (dest/'static/items').glob('*.jpg'):
    with Image.open(jpg) as im:
        pic = ImageOps.exif_transpose(im).convert('RGB')
    pic.thumbnail((448,448),Image.Resampling.LANCZOS)
    pic.save(jpg,format='JPEG',quality=87,optimize=True)
for f in ['babel.config.js','postcss.config.js','vue.config.js','compile.cjs','runtime.js']:
    shutil.copyfile(here/f, P.cwd()/f)
P('public').mkdir(exist_ok=True)
shutil.copyfile(here/'index.html', P('public/index.html'))
