import sys
from PIL import Image
o=sys.argv[1]; c=int(sys.argv[2]); w=int(sys.argv[3]); f=sys.argv[4:]
I=[Image.open(x).convert('RGB') for x in f]; I=[i.resize((w,int(i.height*w/i.width))) for i in I]; h=I[0].height
O=Image.new('RGB',(w*c,h*-(-len(I)//c)))
for k,i in enumerate(I): O.paste(i,(k%c*w,k//c*h))
O.save(o)
