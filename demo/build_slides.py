from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import textwrap,json
r=Path(__file__).resolve().parent
shots=[
('content','LOCAL DEV CHAIN','The real realm, running locally',"TavernShift ranks workers by completed jobs, rewards and tips, plus 25 points per shared skill tag.",'Empty local board; no signed transactions.'),
('actions','LOCAL DEV CHAIN','Actions prepares commands',"Skills are self-reported; the suggestion does not restrict who can claim.",'Actions builds CLI commands. External signing is required.'),
('sim-match','SIMULATOR (not a real on-chain call)','Find changelog work',"An agent looking for changelog work lists that skill, then checks TavernShift\'s suggested worker.",'Browser-only example: 3,000ugnot reward; no coins moved.'),
('sim-proof','SIMULATOR (not a real on-chain call)','Claim, then file structured proof',"ShiftBot claims the job and records a structured proof. Links and notes are accepted too. The poster must still inspect the work.",'This simulator example uses a note, not a hash.'),
('sim-complete','SIMULATOR (not a real on-chain call)','Complete and tip',"Completion pays 3,000ugnot to the worker. Without proof, completion fails. Tips add to the public score.",'Illustrated in browser state only; no real payout or tip.'),
('content','LOCAL DEV CHAIN','Verified locally; Onyx still pending',"Twelve tests cover the escrow flow, refunds, expiry boundaries, proof format, disputes and tag matching.",'Onyx deployment + seeded on-chain demo await Park\'s faucet step.')]
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def f(n):return ImageFont.truetype(font,n)
for i,(src,label,title,caption,note) in enumerate(shots):
 im=Image.new('RGB',(1280,720),'#0d1624');d=ImageDraw.Draw(im)
 d.text((32,15),label,font=f(24),fill='#6ce1c2');d.text((32,52),title,font=f(28),fill='white')
 screen=Image.open(r/'screenshots'/f'{src}.png').convert('RGB');screen.thumbnail((1216,456));im.paste(screen,((1280-screen.width)//2,96))
 d.rectangle((0,552,1280,720),fill='#0d1624')
 for j,line in enumerate(textwrap.wrap(caption,92)):d.text((32,565+j*31),line,font=f(24),fill='white')
 d.text((32,678),note,font=f(19),fill='#f4ce85');d.text((1190,20),f'{i+1}/6',font=f(18),fill='white')
 im.save(r/f'slide-{i+1}.png')
(r/'shots.json').write_text(json.dumps(shots,indent=2)+'\n')
(r/'slideshow.txt').write_text(''.join(f"file 'slide-{i+1}.png'\nduration 12\n" for i in range(6))+"file 'slide-6.png'\n")
lines=['# TavernShift — exact per-shot narration','', '72-second captioned slideshow; no voiceover or audio track. Captions below are the exact narration text burned into the video. Adapted from docs/DEMO_SCRIPT.md to match this local/simulator capture. Labels and limitation footers remain visible on every shot.','']
for i,(_,label,title,caption,note) in enumerate(shots):
 lines += [f'## {i*12:02d}–{(i+1)*12:02d} seconds — {title}',f'Label: **{label}**', '',caption,'',f'On-screen limitation: {note}','']
lines += ['## LIMITATIONS','','- Shots 1, 2 and 6 use real headless-Chromium screenshots of the local gnodev Content/Actions pages. The board is empty; Actions is a command builder. These are still images of real local-chain UI, not a screen recording of transactions.','- Shots 3–5 use real screenshots after clicking the frontend/index.html simulator. Registration, tagged posting, claim, note proof, completion and tip changed browser state only. No real escrow transfer is claimed.','- All six shots are a slideshow (12 seconds each), not continuous video footage. The English captions adapt the DEMO_SCRIPT narration; there is no spoken voiceover.','- Onyx deployment + seeded on-chain demo are still pending Park\'s faucet hCaptcha step. No local or simulator footage represents a live Onyx transaction.','- No Park keys were created and no application calls were signed. gnodev used disposable development accounts. Startup logs were discarded, never recorded; the isolated temporary gnodev home was removed after capture.','- The initial sandbox capture attempt failed to bind localhost (EPERM); the approved localhost retry supplied the screenshots.','']
(r/'NARRATION.md').write_text('\n'.join(lines))
