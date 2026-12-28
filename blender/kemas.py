import glob,os
from PIL import Image
O='/home/user/attendance-app/assets/3d/'
for f in sorted(glob.glob('/home/user/hadir/d3/akhir/*.png')):
    o=O+os.path.basename(f)[:-4]+'.webp'
    if os.path.exists(o) and os.path.getmtime(o)>os.path.getmtime(f):continue
    i=Image.open(f).convert('RGBA')
    if 'kepala' in f:i=i.resize((448,544),Image.LANCZOS)
    i.save(o,quality=84,alpha_quality=88,method=6)
