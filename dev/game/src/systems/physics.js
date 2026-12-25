export const clamp=(x,a,b)=>Math.max(a,Math.min(x,b))
export const junction=(x,y,r=0)=>x>=22+(-86-y)*.48+r&&x<=40+(-71-y)*.3-r&&y>=-111+r&&y<=-86+(x-22)*5/6+12
export function mosqueFloor(x,y,prev){
 if(Math.abs(x)>9.39||Math.abs(y)>7.44)return -1
 if(x< -7.92&&y>=-2.65&&y<=5.35){
  const h=clamp((y+2.56)*.567,0,4.4)
  return Math.abs(h-prev)<.41?h:-1
 }
 if(prev>4.05){
  if(y>5.35&&x< -7.92)return 4.4
  if(x< -7.92||y<5.61&&x<0||x<7.04&&y<0||x>=0&&y>=0&&Math.hypot(x/6.65,y/5.25)<1.07)return -1
  return 4.4
 }
 if(prev>.36||x< -7.53&&y> -2.55||Math.abs(x-3.12)<1.26&&Math.abs(y+5.88)<1.35||Math.hypot(x-5.8,y+5.9)<1.47)return -1
 return 0
}
export function garden(x,y,r,air){
 const a=Math.abs(x+9)
 if(a>3.12-r&&a<31.7+r&&Math.abs(y-10.95)<r+.23)return true
 if(a>3.53-r&&a<21.65+r&&Math.abs(y+26)<r+.25)return true
 if(Math.abs(a-3.65)<.94+r&&(Math.abs(y-13)<2+r||Math.abs(y+29)<2+r))return true
 if(Math.abs(a-3.35)<.25+r&&[8.6,19,24,-25].some(b=>Math.abs(y-b)<.25+r))return true
 for(const c of [-30,11]){
  let u=Math.abs(x-c),v=Math.abs(y-12)
  if(Math.abs(u-3.8)<r+.1&&v<2.9+r||Math.abs(v-2.8)<r+.1&&u>1.78-r&&u<3.8+r)return true
 }
 if(Math.abs(y+3.95)<r+.5&&a<3.5+r&&air<1.1)return true
 if(Math.abs(x+27.6)<.91+r&&Math.abs(y+11)<1.3+r||Math.abs(x+24.6)<.91+r&&Math.abs(y+20)<1.3+r)return true
 return false
}
export function palaceBlocked(x,y){
 if(Math.abs(x)>13.45||y< -10.4||y>20.4)return true
 if(y<2.5)return (Math.abs(Math.abs(x)-10)<1.75&&Math.abs(y+4)<3.55)||(Math.abs(Math.abs(x)-6)<1.68&&Math.abs(y+4)<1.4)
 const u=Math.abs(x)
 if(u>2.3&&[3,9,15].some(c=>Math.abs(y-c)<.5))return true
 if(Math.abs(u-2.75)<.48&&!([6,12,18].some(c=>Math.abs(y-c)<.94)))return true
 return u>8&&u<13.2&&[6,12,18].some(c=>Math.abs(y-c)<1.61)
}
