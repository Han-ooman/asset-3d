const rad=Math.PI/180
// Map +Y runs inland. At the reference heading the red north tick is 65° clockwise.
export const reference=-145*rad
export const northAngle=theta=>-80*rad-theta
export const sx=1.4,sy=1.25
export const gates=[
 [9,-4,'Alun-alun',-11.75,-6.1],
 [29,-22,'Sungai',-5,-8.25],
 [48,-4,'Kampung',11.8,0],
 [29,13,'Kebun',0,8.2]]
export function solar(hour){
 const a=(hour-6)*Math.PI/12,above=hour>6&&hour<18
 const rise=Math.max(0,Math.sin(a)),e=Math.cos(a),h=Math.sin(10*rad),c=Math.cos(10*rad)
 return {x:e*h,y:rise,z:-e*c,above,elevation:Math.asin(rise)/rad,fade:Math.min(1,rise*9)}
}
export function compass(c,theta,hour){
 const a=northAngle(theta),sun=solar(hour)
 c.clearRect(0,0,180,180);c.save();c.translate(90,90)
 function circle(r,col){c.fillStyle=col;c.beginPath();c.arc(0,0,r,0,Math.PI*2);c.fill()}
 circle(88,'#fff9ebcc');circle(85,'#0a1c22f5')
 c.textAlign='center';c.textBaseline='middle'
 for(let i=0;i<48;i++){
  c.save();c.rotate(a+i*Math.PI/24)
  c.fillStyle=i%3?'#93a7a6':'#f5ead3';c.fillRect(-1.5,-80,3,i%3?5:10)
  if(!i){c.fillStyle='#ff4d44';c.beginPath();c.moveTo(0,-84);c.lineTo(-9,-63);c.lineTo(9,-63);c.fill()}
  c.restore()
 }
 for(let j=0;j<4;j++){
  let t=a+j*Math.PI/2
  c.font='bold 22px system-ui';c.fillStyle=j===0?'#ff7464':j===1?'#ffce54':'#fff'
  c.fillText('UTSB'[j],51*Math.sin(t),-51*Math.cos(t))
 }
 c.font='bold 31px system-ui';c.fillStyle='white'
 c.fillText('UTSB'[(Math.round(-a/(Math.PI/2))%4+4)%4],0,0)
 if(sun.above){
  let t=a+Math.PI/2
  c.translate(72*Math.sin(t)*sun.z/(-Math.cos(10*rad)),72*Math.cos(t)*sun.z/Math.cos(10*rad))
  circle(9,'#ffbe22');circle(5,'#fff5b5')
 }
 c.restore()
}
