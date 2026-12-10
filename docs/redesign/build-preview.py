import re,sys
src='/home/user/thetimekeep/docs/index.html'; out='/home/user/thetimekeep/docs/redesign/index.html'
h=open(src).read()
def rep(a,b,req=True):
    global h
    if a not in h:
        if req: print("MISS:",a[:80])
        return
    h=h.replace(a,b)
# --- paths
rep('src="img/bands/','src="../img/bands/')
rep('<title>The Time Keep Portal (mockup)</title>','<title>The Time Keep · Portal (redesign preview)</title>')
# --- copy
rep('<div class="hero"><h1>Good evening</h1><p class="sub">Here is the shop today, Thursday, December 10.</p></div>',
    '<div class="hero"><p class="kicker">Thursday, December 10</p><h1>${S.svc.filter(w=>w.stage<6).length} watches on the bench.</h1><p class="sub">${S.svc.filter(w=>w.stage==4).length} waiting on a part. ${S.svc.filter(w=>w.stage==2).length} estimates out with clients.</p></div>')
rep('const lv=[["Urgent","lv-urgent"],["This week","lv-week"],["Good to know","lv-fyi"]];','const lv=[["Today","lv-urgent"],["This week","lv-week"],["For the record","lv-fyi"]];')
rep('<div class="card"><h2>Needs your attention</h2>','<div class="card"><h2>To do</h2>')
rep('''<p class="sub">Here's where your watches are. We'll email you at every step.</p>''','''<p class="sub">Your watches and what you owe. We email you each time a watch moves to the next step.</p>''')
rep('<h1>Hi ${me.name.split(" ").at(0)}</h1>','<p class="kicker">Account ${me.id}</p><h1>${me.name}</h1>')
rep('<h1>Hi Tasha</h1><p class="sub">Your bands from The Time Keep. Nice month so far: ${decSold} sold for ${money(decRev)}.</p>','<p class="kicker">Band seller</p><h1>Tasha R.</h1><p class="sub">December so far: ${decSold} bands sold for ${money(decRev)}.</p>')
# --- emoji / decorative glyphs
rep('<b>📦 ${r.ship.n} bands are on the way</b>','<b>${r.ship.n} bands are on the way</b>')
rep('<div class="ico-l">♻</div>','<div class="ico-l">02</div>'); rep('<div class="ico-l">$</div>','<div class="ico-l">01</div>')
rep('<span class="chip">⌚ ${w.id} ${w.brand}</span>','<span class="chip">${w.id} ${w.brand}</span>')
rep('<div class="sq-pic">⌚${realImg','<div class="sq-pic">${realImg')
rep('<p class="photo-credit">','<p class="photo-credit" hidden>')
# --- footer
rep('<main id="app"></main>','''<main id="app"></main>
<footer class="foot"><div class="foot-in">
  <div><span class="foot-mark">The Time Keep</span><p>Watch repair, bands and parts.<br>21001 N Tatum Blvd, Suite 1630-252<br>Phoenix, Arizona 85050</p></div>
  <div><p>All repairs are done in-house.<br>Every repair carries a 6-month warranty.<br>Watches travel by USPS or UPS, insured.</p></div>
  <div class="foot-small"><p>Preview of the portal design. Sample data, nothing is saved.<br>Band photos are the shop's own. Other watch and part photos from <a href="https://commons.wikimedia.org/" target="_blank" rel="noopener">Wikimedia Commons</a> (<a href="https://github.com/demynyc/thetimekeep/blob/main/docs/PHOTO-CREDITS.md" target="_blank" rel="noopener">credits</a>).</p></div>
</div></footer>''')
# --- no gimmick motion
rep('function animate(){if(RM)return;','function animate(){return;')
css=open('/tmp/rd/redesign.css').read()
rep('</style>',css+'\n</style>')
open(out,'w').write(h)
print("built")
