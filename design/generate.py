"""Generate editable SVG handoff screens; no external dependencies."""
from pathlib import Path
from html import escape
import base64
ROOT=Path(__file__).parent
FONT_DATA=base64.b64encode((ROOT/"fonts/Manrope.ttf").read_bytes()).decode()
NAMES={'schedule':'Расписание','groups':'Выбор группы','changes':'Изменения','settings':'Настройки','empty':'Нет занятий','offline':'Без сети','details':'Детали пары'}
class Screen:
 def __init__(self,platform,light=False):
  self.ios=platform=='ios'; self.w=393 if self.ios else 412; self.h=852 if self.ios else 892
  self.bg=('#F2F2F7' if light else '#000000') if self.ios else ('#F7F8FF' if light else '#101218')
  self.surface=('#FFFFFF' if light else '#1C1C1E') if self.ios else ('#ECEEF9' if light else '#1C202B')
  self.fg='#191C24' if light else '#F5F5FA'; self.muted='#656B7A' if light else '#A5A7B3'
  self.accent=('#0066D6' if light else '#69ABFF') if self.ios else ('#4056B4' if light else '#B9C4FF')
  self.tint=('#DCEBFF' if light else '#112B46') if self.ios else ('#DEE3FF' if light else '#2D3B70')
  self.radius=18 if self.ios else 24
  self.s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}"><title>Расписание НХТК</title><defs><style>@font-face {{font-family:Manrope;src:url(data:font/ttf;base64,{FONT_DATA}) format("truetype");font-weight:200 800;}} text {{font-family:Manrope,sans-serif;}}</style></defs>']; self.rect(0,0,self.w,self.h,self.bg,0)
 def rect(self,x,y,w,h,c,r=None): self.s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{self.radius if r is None else r}" fill="{c}"/>')
 def text(self,x,y,t,size=15,color=None,weight=400): self.s.append(f'<text x="{x}" y="{y}" font-family="Manrope, sans-serif" font-size="{size}" font-weight="{weight}" fill="{color or self.fg}">{escape(t)}</text>')
 def line(self,x,y,w): self.rect(x,y,w,1,self.muted,0); self.s[-1]=self.s[-1].replace('/>',' opacity="0.18"/>')
 def icon(self,x,y,name,color=None):
  paths={'calendar':'M3 5h18v16H3z M7 2v6 M17 2v6 M3 11h18 M7 15h2 M13 15h3','change':'M4 8a8 8 0 0 1 14-2l3 3 M21 3v6h-6 M20 16a8 8 0 0 1-14 2l-3-3 M3 21v-6h6','settings':'M9 3h6l1 4 4 1v8l-4 1-1 4H9l-1-4-4-1V8l4-1z M15 12a3 3 0 1 0-6 0 3 3 0 0 0 6 0','search':'M16 16l5 5 M18 10a8 8 0 1 0-16 0 8 8 0 0 0 16 0','back':'M15 4l-8 8 8 8','check':'M4 12l5 5L21 5','book':'M3 4h7l2 2 2-2h7v16h-7l-2 2-2-2H3z M12 6v16','wifi':'M2 8q10-9 20 0 M6 12q6-6 12 0 M10 16q2-2 4 0 M3 2l18 20'}
  self.s.append(f'<path d="{paths.get(name,paths["calendar"])}" transform="translate({x} {y})" fill="none" stroke="{color or self.muted}" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>')
 def base(self,title,sub='',active=0,back=False):
  self.text(24,32,'9:41',14,weight=600)
  for i in range(4): self.rect(self.w-88+i*5,29-i*3,3,5+i*3,self.fg,1)
  self.rect(self.w-57,20,27,12,self.muted,3); self.rect(self.w-55,22,21,8,self.fg,1)
  y=100 if self.ios else 102
  if back: self.icon(20,58,'back',self.accent)
  self.text(20,y,title,32 if self.ios else 28,weight=700 if self.ios else 500)
  if sub:self.text(21,y+27,sub,13,self.muted)
  if active is not None:
   by=self.h-98; self.rect(0,by,self.w,98,self.surface,0);self.line(0,by,self.w)
   for i,(label,icon) in enumerate([('Расписание','calendar'),('Изменения','change'),('Настройки','settings')]):
    x=self.w*(i+.5)/3
    if i==active and not self.ios:self.rect(x-31,by+8,62,32,self.tint,16)
    self.icon(x-12,by+13,icon,self.accent if i==active else self.muted);self.text(x-34,by+62,label,11,self.accent if i==active else self.muted,600 if i==active else 400)
  self.rect(self.w/2-66,self.h-13,132,5,self.fg,3)
 def button(self,y,label):
  self.rect(20,y,self.w-40,52,self.accent,14 if self.ios else 26);self.text(40,y+32,label,16,self.bg,600)
 def group(self,y=150):
  self.rect(20,y,self.w-40,62,self.surface);self.text(36,y+25,'МОЯ ГРУППА',10,self.muted,600);self.text(36,y+48,'ИС-23-1',19,weight=600);self.text(self.w-106,y+38,'Сменить',14,self.accent)
 def week(self,y=232):
  self.text(20,y,'14–20 декабря',17,weight=600);self.text(self.w-95,y,'Сегодня',13,self.accent)
  for i,d in enumerate(['ПН','ВТ','СР','ЧТ','ПТ','СБ','ВС']):
   x=20+i*(self.w-40)/7; w=(self.w-40)/7-4
   if i==3:self.rect(x,y+15,w,63,self.accent,15 if self.ios else 20)
   self.text(x+10,y+37,d,10,self.bg if i==3 else self.muted,600);self.text(x+9,y+62,str(14+i),18,self.bg if i==3 else self.fg,600)
 def lesson(self,y,time,end,title,teacher,room,live=False):
  self.text(20,y+24,time,14,weight=600);self.text(20,y+45,end,12,self.muted)
  self.rect(83,y,self.w-103,117,self.tint if live else self.surface)
  if live:self.rect(83,y+20,3,77,self.accent,1)
  self.text(99,y+23,'ИДЁТ СЕЙЧАС' if live else 'СЛЕДУЮЩАЯ ПАРА',10,self.accent if live else self.muted,600)
  self.text(99,y+49,title,16,weight=600);self.text(99,y+74,teacher,12,self.muted);self.text(99,y+99,room,12,self.accent)
 def finish(self):return ''.join(self.s)+'</svg>'
def make(platform,kind,light=False):
 s=Screen(platform,light);w=s.w
 if kind in ('schedule','offline'):
  s.base('Расписание','НХТК им. Д. И. Менделеева');s.group();s.week();y=338
  if kind=='offline':
   s.rect(20,327,w-40,54,s.tint,14);s.text(35,350,'Нет сети · сохранённое расписание',13,s.accent,600);s.text(35,369,'Обновлено сегодня в 08:15',11,s.muted);y=397
  else:s.text(20,330,'Четверг, 17 декабря · 3 пары',13,s.muted);y=348
  s.lesson(y,'09:50','11:20','Математика','Иванова О. В.','Каб. 304 · корпус 1',True)
  s.text(99,y+140,'Перемена 20 минут',11,s.muted)
  s.lesson(y+157,'11:40','13:10','Информатика','Петров А. С.','Каб. 218 · корпус 1')
  if kind=='schedule':s.text(20,674,'До конца пары',13,s.muted);s.text(w-121,675,'00:42:18',19,s.accent,600);s.rect(20,694,w-40,4,s.surface,2);s.rect(20,694,178,4,s.accent,2)
 elif kind=='groups':
  s.base('Выбор группы','Найдите свою учебную группу',None,True);s.rect(20,154,w-40,50,s.surface,13 if s.ios else 25);s.icon(34,167,'search');s.text(69,185,'Поиск группы',16,s.muted)
  s.text(20,242,'ТЕКУЩАЯ ГРУППА',11,s.muted,600);s.rect(20,259,w-40,65,s.tint);s.text(38,299,'ИС-23-1',18,weight=600);s.icon(w-59,279,'check',s.accent)
  s.text(20,365,'ВСЕ ГРУППЫ',11,s.muted,600)
  for i,t in enumerate(['ИС-23-1','ИС-23-2','ИС-24-1','ИС-24-2','М-23-1']):
   y=382+i*59;s.rect(20,y,w-40,58,s.surface,0);s.text(38,y+36,t,17);s.text(w-48,y+35,'›',22,s.muted)
  s.text(20,728,'Выбор сохранится на этом устройстве',12,s.muted)
 elif kind=='changes':
  s.base('Изменения','Группа ИС-23-1 · история обновлений',1);s.text(20,172,'Сегодня, 17 декабря',14,s.muted,600)
  for y,tag,title,a,b,c in [(193,'КАБИНЕТ','Информатика','11:40–13:10 · Петров А. С.','Было: кабинет 210','Стало: кабинет 218'),(403,'ВРЕМЯ','Математика','Иванова О. В.','Было: 08:00–09:30','Стало: 09:50–11:20')]:
   s.rect(20,y,w-40,186,s.surface);s.text(36,y+27,tag,10,s.accent,600);s.text(w-70,y+27,'08:15',11,s.muted);s.text(36,y+59,title,20,weight=600);s.text(36,y+85,a,12,s.muted);s.line(36,y+102,w-72);s.text(36,y+130,b,14,s.muted);s.text(36,y+160,c,14,s.accent,600)
  s.text(20,635,'Показаны изменения после синхронизации.',12,s.muted);s.text(20,655,'Данные в макете — пример.',12,s.muted)
 elif kind=='settings':
  s.base('Настройки','Всё важное — под рукой',2);s.group(153)
  for y,label,rows in [(249,'РАСПИСАНИЕ',[('Напоминания','За 10 минут'),('Автообновление','Включено'),('Обновить сейчас','08:15')]),(496,'ПРИЛОЖЕНИЕ',[('Тема оформления','Системная'),('О приложении','1.5.0'),('Поделиться','›')])]:
   s.text(20,y,label,11,s.muted,600);s.rect(20,y+16,w-40,192,s.surface)
   for i,(a,b) in enumerate(rows):
    yy=y+16+i*64;s.text(36,yy+26,a,16);s.text(36,yy+47,b,12,s.accent if i==0 else s.muted)
    if i<2:s.line(36,yy+63,w-72)
    if a=='Автообновление':s.rect(w-81,yy+19,45,26,s.accent,13);s.rect(w-60,yy+22,20,20,s.bg,10)
    else:s.text(w-49,yy+37,'›',22,s.muted)
 elif kind=='empty':
  s.base('Расписание','НХТК им. Д. И. Менделеева');s.group();s.week();s.rect(145,383,104,104,s.tint,36);s.icon(185,423,'book',s.accent);s.text(78,537,'Сегодня без занятий',22,weight=600);s.text(67,571,'На выбранный день пар нет.',16,s.muted);s.text(58,596,'Можно посмотреть другой день.',15,s.muted);s.button(634,'Вернуться к сегодняшнему дню')
 elif kind=='details':
  s.base('Расписание','НХТК им. Д. И. Менделеева',None);s.group();s.week()
  s.rect(0,0,w,s.h,'#000000',0);s.s[-1]=s.s[-1].replace('/>',' opacity="0.58"/>')
  s.rect(0,331,w,s.h-331,s.surface,30 if s.ios else 28);s.rect(w/2-19,342,38,5,s.muted,3);s.text(24,391,'Пара',14,s.muted);s.text(w-82,391,'Готово',14,s.accent,600);s.text(24,439,'Математика',28,weight=600);s.text(24,467,'Четверг, 17 декабря',15,s.muted)
  for i,(a,b) in enumerate([('Время','09:50–11:20'),('Преподаватель','Иванова О. В.'),('Аудитория','304 · корпус 1'),('Группа','ИС-23-1')]):
   yy=515+i*66;s.text(24,yy,a,12,s.muted);s.text(24,yy+25,b,17);s.line(24,yy+40,w-48)
  s.text(24,s.h-48,'Данные обновлены сегодня в 08:15',12,s.muted)
 return s.finish()
for p in ['ios','android']:
 (ROOT/p).mkdir(exist_ok=True)
 for k in NAMES:
  (ROOT/p/f'{k}.svg').write_text(make(p,k),encoding='utf-8')
 (ROOT/p/'schedule-light.svg').write_text(make(p,'schedule',True),encoding='utf-8')
