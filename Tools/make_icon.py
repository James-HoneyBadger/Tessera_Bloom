from PIL import Image, ImageDraw
from pathlib import Path
import json
im=Image.new('RGB',(1024,1024))
d=ImageDraw.Draw(im)
for y in range(1024):
    t=y/1023
    d.line((0,y,1024,y),fill=(int(22+12*t),int(52+24*t),int(41+13*t)))
# original pixel sprout, designed for small-screen recognition.
pixels={(3,5):'#9ED4A9',(3,4):'#9ED4A9',(3,3):'#A1D9AE',(2,3):'#8CCB96',(1,2):'#8CCB96',(1,1):'#D5E8AC',(2,2):'#A6D8A2',(4,2):'#ABD9A5',(5,1):'#F4CE83',(5,2):'#E6B871',(4,3):'#A8DDAF',(2,6):'#DCE8AE',(3,6):'#A1D9AE',(4,6):'#DCE8AE'}
for (x,y),c in pixels.items():
    left=188+x*92; top=146+y*92
    d.rounded_rectangle((left,top,left+79,top+79), radius=19, fill=c)
for parent,platform in [('PatternGarden','ios'),('PatternGardenWatch','watchos')]:
    base=Path(parent)/'Assets.xcassets'
    dest=base/'AppIcon.appiconset'
    dest.mkdir(parents=True,exist_ok=True)
    im.save(dest/'AppIcon.png')
    (base/'Contents.json').write_text(json.dumps({"info":{"author":"xcode","version":1}},indent=2)+'\n')
    item={"filename":"AppIcon.png","idiom":"universal","size":"1024x1024"}
    if platform=='watchos': item['platform']='watchos'
    (dest/'Contents.json').write_text(json.dumps({"images":[item],"info":{"author":"xcode","version":1}},indent=2)+'\n')
