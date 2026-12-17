"""End-to-end checks of the public website against a running API.

Start the API with sample data (apps/api: db:migrate, db:seed,
admin:add owner@joby.test Owner, dev with DEV_LOGIN=true) and the website, then:

    pip install playwright && playwright install chromium
    WEB_URL=http://localhost:3000 API_URL=http://localhost:8787 python3 e2e/run.py

Run it on a freshly seeded database: the counts below depend on the sample jobs.
"""
import base64, json, os, pathlib, tempfile, time, urllib.error, urllib.request
from playwright.sync_api import sync_playwright, expect
B=os.environ.get("WEB_URL","http://localhost:3000"); API=os.environ.get("API_URL","http://localhost:8787")
S=os.environ.get("SHOTS",tempfile.mkdtemp())+"/"
AXE=pathlib.Path(__file__).resolve().parents[1]/"node_modules/axe-core/axe.min.js"

def api(method,path,body=None,token=None,raw=None,ctype="application/json"):
    headers={"Content-Type":ctype}
    if token: headers["Authorization"]="Bearer "+token
    data=raw if raw is not None else (None if body is None else json.dumps(body).encode())
    try:
        with urllib.request.urlopen(urllib.request.Request(API+path,data=data,headers=headers,method=method)) as r:
            text=r.read(); return r.status,(json.loads(text) if text else None)
    except urllib.error.HTTPError as e:
        text=e.read(); return e.code,(json.loads(text) if text else None)
results=[]
def check(name, fn):
    try: fn(); results.append(("PASS",name))
    except Exception as e: results.append(("FAIL",name+" :: "+str(e).split("\n")[0][:200]))
def ev(page): page.add_init_script("window.__ev=[];addEventListener('joby:analytics',e=>window.__ev.push(e.detail.event))")
def overflow(page): return page.evaluate("document.documentElement.scrollWidth - innerWidth")
with sync_playwright() as p:
    br=p.chromium.launch()
    errors=[]
    def newpage(w,h,**kw):
        c=br.new_context(viewport={"width":w,"height":h},permissions=["clipboard-read","clipboard-write"],**kw); pg=c.new_page(); ev(pg)
        pg.on("console",lambda m: errors.append(m.text) if m.type=="error" else None)
        pg.on("pageerror",lambda e: errors.append(str(e)))
        return pg
    d=newpage(1280,900)
    d.goto(B+"/")
    d.screenshot(path=S+"home.png",full_page=True)
    def home_search():
        d.fill("#home-search","designer"); d.press("#home-search","Enter"); d.wait_for_url("**/jobs?q=designer")
        expect(d.locator(".job-card")).to_have_count(3)
    check("home search",home_search)
    def clear():
        d.locator(".filters .text-button").click(); d.wait_for_url(B+"/jobs"); expect(d.locator(".job-card")).to_have_count(8)
    check("clear filters",clear)
    def filt():
        d.select_option("#side-mode","remote"); d.wait_for_url("**mode=remote**"); expect(d.locator(".results > .note")).to_be_visible(); expect(d.locator(".job-card .tag--locked")).to_have_count(0)
        d.select_option("#side-location","riyadh"); d.wait_for_url("**location=riyadh**"); expect(d.locator(".results .status")).to_be_visible()
        d.locator(".results .status a").click(); d.wait_for_url(B+"/jobs"); expect(d.locator("#side-mode")).to_have_value("")
    check("filters, empty state, reset selects",filt)
    def pages():
        d.locator(".pagination a",has_text="2").click(); d.wait_for_url("**page=2"); expect(d.locator('.page-link[aria-current="page"]')).to_have_text("2")
        d.locator('.pagination a[aria-label="Next"]').click(); d.wait_for_url("**page=3"); expect(d.locator(".job-card")).to_have_count(4)
    check("pagination",pages)
    def sort():
        d.goto(B+"/jobs"); d.locator(".sort select").select_option("closing"); d.wait_for_url("**sort=closing"); expect(d.locator(".job-card").first).to_contain_text("Marketing Intern")
    check("sort closing soon",sort)
    d.goto(B+"/jobs"); d.screenshot(path=S+"jobs.png")
    def modal():
        d.locator(".job-card",has_text="Senior Flutter Developer").click(); d.wait_for_url("**job=**"); expect(d.locator("dialog.modal")).to_be_visible()
        expect(d.locator("dialog.modal")).to_contain_text("What you will do")
        d.screenshot(path=S+"modal.png")
        d.locator("dialog.modal").get_by_role("button",name="Share").click(); expect(d.locator("dialog.modal .toast")).to_have_text("Link copied")
        assert "/jobs?job=00000000" in d.evaluate("navigator.clipboard.readText()")
        with d.context.expect_page() as pop: d.locator("dialog.modal").get_by_role("link",name="Apply now").click()
        pop.value.close()
        d.keyboard.press("Escape"); d.wait_for_url(B+"/jobs"); expect(d.locator("dialog.modal")).to_have_count(0)
        e=d.evaluate("window.__ev"); assert e==["job_card_click","job_details_view","apply_now_click"],e
    check("details modal, share, apply, escape, events",modal)
    def focus():
        assert d.evaluate("document.activeElement?.classList.contains('job-card')")
    check("focus returns to the card",focus)
    def locked():
        d.evaluate("window.__ev=[]")
        d.locator(".job-card",has_text="Data Analyst").click(); d.wait_for_url("**job=**"); m=d.locator("dialog.modal"); expect(m).to_contain_text("details are in the app")
        html=d.content(); assert "What you will do" not in m.inner_text() and "example.com/apply/1003" not in html
        d.screenshot(path=S+"locked.png")
        e=d.evaluate("window.__ev"); assert e==["locked_job_click"],e
        m.get_by_role("link",name="Get the app").click(); d.wait_for_url("**/download")
    check("locked job leaks nothing and links to the app",locked)
    def lockedraw():
        import urllib.request
        raw=urllib.request.urlopen(B+"/jobs?job=00000000-0000-4000-8000-000000001003").read().decode()
        assert "example.com/apply/1003" not in raw and "join a small" not in raw and "Relevant experience" not in raw
        assert "Details are available in the JOBY mobile app" in raw
    check("locked job server response",lockedraw)
    for jid,name in [("00000000-0000-4000-8000-000000001090","expired"),("00000000-0000-4000-8000-000000001091","draft"),("garbage","malformed")]:
        def gone(jid=jid):
            d.goto(B+"/jobs?job="+jid); expect(d.locator("dialog.modal")).to_contain_text("no longer available")
            d.locator("dialog.modal").get_by_role("button",name="Close").click(); expect(d.locator("dialog.modal")).to_have_count(0)
        check(name+" link shows unavailable",gone)
    def lang():
        d.goto(B+"/jobs?job=00000000-0000-4000-8000-000000001001"); expect(d.locator("dialog.modal")).to_be_visible(); d.keyboard.press("Escape"); d.wait_for_url(B+"/jobs"); expect(d.locator("dialog.modal")).to_have_count(0)
        d.get_by_role("link",name="العربية").click(); d.wait_for_url("**/ar/jobs"); assert d.evaluate("document.documentElement.dir")=="rtl"
        d.screenshot(path=S+"jobs-ar.png")
        d.locator(".job-card").first.click(); expect(d.locator("dialog.modal")).to_be_visible(); d.screenshot(path=S+"modal-ar.png")
        d.goto(B+"/ar/jobs?job=00000000-0000-4000-8000-000000001017"); expect(d.locator("dialog.modal")).to_contain_text("متاحة بالإنجليزية فقط")
    check("Arabic, RTL and English fallback",lang)
    def og():
        d.goto(B+"/jobs?job=00000000-0000-4000-8000-000000001001")
        assert d.locator('meta[property="og:title"]').get_attribute("content").startswith("Senior Flutter Developer")
        assert d.locator('meta[name="robots"]').count()==0
    check("share metadata, indexable",og)
    def extra():
        d.goto(B+"/jobs?job=00000000-0000-4000-8000-000000001001"); m=d.locator("dialog.modal")
        expect(m).to_contain_text("Requirements"); expect(m).to_contain_text("Negotiable"); expect(m).to_contain_text("Clear written communication")
        d.goto(B+"/ar/jobs?job=00000000-0000-4000-8000-000000001001"); expect(d.locator("dialog.modal")).to_contain_text("المتطلبات")
    check("requirements and salary in both languages",extra)
    def admin_flow():
        status,session=api("POST","/v1/auth/dev",{"email":"owner@joby.test"}); assert status==200,session
        t=session["token"]; stamp=str(int(time.time()))
        status,cat=api("POST","/v1/admin/categories",{"nameEn":"Hospitality "+stamp,"nameAr":"ضيافة "+stamp},t); assert status==201,cat
        png=base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpMIQAAAABJRU5ErkJggg==")
        status,logo=api("POST","/v1/admin/logos",token=t,raw=png,ctype="image/png"); assert status==201 or status==200,logo
        title="Head Chef "+stamp
        job={"titleEn":title,"titleAr":"رئيس طهاة "+stamp,"companyName":"Nile Kitchen "+stamp,"categoryId":cat["id"],"locationId":None,"jobType":"fullTime","workMode":"onSite","level":"lead",
             "descriptionEn":"## Kitchen\n- Lead the **team**\n<img src=x onerror=window.__x=1>","descriptionAr":"## المطبخ\n- قيادة الفريق","requirementsEn":"- Five years","requirementsAr":"- خمس سنوات","salaryText":"<b>30k</b>",
             "applyUrl":"mailto:chef@example.com","expiresOn":time.strftime("%Y-%m-%d",time.gmtime(time.time()+20*86400)),"visibility":"public","companyLogoKey":logo["key"]}
        status,made=api("POST","/v1/admin/jobs",{"job":job,"publish":True},t); assert status==201,made
        jid=made["job"]["id"]
        d.goto(B+"/jobs"); card=d.locator(".job-card",has_text=title); expect(card).to_have_count(1)
        img=card.locator("img"); expect(img).to_have_count(1); d.wait_for_function("[...document.querySelectorAll('.job-card img')].every(i=>i.complete&&i.naturalWidth>0)")
        d.goto(B+"/jobs?category="+cat["id"]); expect(d.locator(".job-card")).to_have_count(1)
        d.goto(B+"/jobs?q="+stamp); d.locator(".job-card",has_text=title).click(); m=d.locator("dialog.modal"); expect(m).to_contain_text("Lead the team")
        expect(m).to_contain_text("<img src=x"); expect(m).to_contain_text("<b>30k</b>"); assert d.evaluate("window.__x") is None
        assert m.get_by_role("link",name="Apply now").get_attribute("href")=="mailto:chef@example.com"
        m.get_by_role("link",name="Apply now").evaluate("a=>a.addEventListener('click',e=>e.preventDefault())"); m.get_by_role("link",name="Apply now").click(); d.wait_for_timeout(800)
        d.goto(B+"/ar/jobs?job="+jid); expect(d.locator("dialog.modal")).to_contain_text("خمس سنوات")
        status,report=api("GET","/v1/admin/analytics",token=t); assert status==200
        mine={row["event"]:row["count"] for row in report["daily"]}
        assert mine.get("apply_now_click",0)>=1 and mine.get("job_details_view",0)>=1 and mine.get("locked_job_click",0)>=1,mine
        api("POST",f"/v1/admin/jobs/{jid}/actions",{"action":"lock"},t)
        d.goto(B+"/jobs?job="+jid); m=d.locator("dialog.modal"); expect(m).to_contain_text("details are in the app")
        html=d.content(); assert "Lead the" not in html and "chef@example.com" not in html and "30k" not in html
        api("POST",f"/v1/admin/jobs/{jid}/actions",{"action":"unlock"},t)
        api("POST",f"/v1/admin/jobs/{jid}/actions",{"action":"close"},t)
        d.goto(B+"/jobs?job="+jid); expect(d.locator("dialog.modal")).to_contain_text("no longer available")
        d.goto(B+"/jobs?q="+stamp); expect(d.locator(".job-card")).to_have_count(0)
        status,_=api("DELETE",f"/v1/admin/categories/{cat['id']}?reassignTo=operations",token=t); assert status==204,status
        api("POST","/v1/auth/logout",token=t); status,_=api("GET","/v1/admin/jobs",token=t); assert status==401
    check("admin publishes, visitor sees; lock, close, analytics, sign-out",admin_flow)
    for w,h,tag in [(390,844,"mobile"),(768,1024,"tablet"),(1280,900,"desktop")]:
        pg=newpage(w,h,has_touch=w<500)
        for path in ["/","/jobs","/download","/ar","/ar/jobs","/ar/download","/nope","/jobs?job=00000000-0000-4000-8000-000000001001"]:
            def ov(path=path,pg=pg):
                pg.goto(B+path); pg.wait_for_load_state("networkidle"); assert overflow(pg)<=0, f"overflow {overflow(pg)}"
            check(f"no horizontal overflow {tag} {path}",ov)
        pg.goto(B+"/jobs"); pg.screenshot(path=S+f"jobs-{tag}.png")
    m=newpage(390,844,has_touch=True)
    def sheet():
        m.goto(B+"/jobs"); m.locator(".filters-toggle").click(); s=m.locator("dialog.sheet"); expect(s).to_be_visible()
        m.screenshot(path=S+"sheet.png")
        m.select_option("#sheet-type","internship"); assert "type=" not in m.url
        s.get_by_role("button",name="Show results").click(); m.wait_for_url("**type=internship"); expect(m.locator(".job-card")).to_have_count(1); expect(m.locator(".badge")).to_have_text("1")
    check("mobile filter sheet",sheet)
    def nav():
        m.goto(B+"/"); m.locator(".bottom-nav a",has_text="Jobs").click(); m.wait_for_url("**/jobs"); expect(m.locator('.bottom-nav a[aria-current="page"]')).to_contain_text("Jobs")
        m.screenshot(path=S+"m-jobs.png"); m.locator(".job-card").first.click(); expect(m.locator("dialog.modal")).to_be_visible(); m.screenshot(path=S+"m-modal.png")
    check("mobile navigation and modal",nav)
    def headers():
        r=d.goto(B+"/"); h=r.headers
        for k in ["content-security-policy","x-content-type-options","x-frame-options","referrer-policy","permissions-policy","strict-transport-security"]: assert k in h,k
        assert "x-powered-by" not in h
        nonce=h["content-security-policy"].split("'nonce-")[1].split("'")[0]
        assert d.evaluate("[...document.scripts].every(s=>s.type==='application/ld+json'||s.nonce)")
        assert nonce!=d.goto(B+"/").headers["content-security-policy"].split("'nonce-")[1].split("'")[0]
    check("security headers and fresh nonce",headers)
    def csp_blocks():
        d.goto(B+"/jobs")
        d.evaluate("const s=document.createElement('div');s.innerHTML='<img src=x onerror=\"window.__x=1\">';document.body.append(s)")
        d.wait_for_timeout(500); assert d.evaluate("window.__x")is None
    before=len(errors); check("CSP blocks an injected inline handler",csp_blocks); del errors[before:]
    def api():
        import urllib.request,urllib.error,json
        def post(body,origin=B,ctype="application/json",method="POST"):
            h={"Content-Type":ctype}
            if origin: h["Origin"]=origin
            try: return urllib.request.urlopen(urllib.request.Request(B+"/api/events",data=body,headers=h,method=method)).status
            except urllib.error.HTTPError as e: return e.code
        ok=json.dumps({"event":"apply_now_click","jobId":"00000000-0000-4000-8000-000000001001"}).encode()
        got=[post(ok),post(ok,origin="http://evil.example"),post(ok,origin=None),post(ok,ctype="text/plain"),post(b"{}"),post(b"x"*5000),post(None,method="GET")]
        assert got==[204,403,403,415,400,413,405],got
        codes=[post(ok) for _ in range(70)]; assert codes[0]==204 and codes[-1]==429,codes[-5:]
    check("events endpoint validation and rate limit",api)
    axe=AXE.read_text()
    a11y=[]
    for w,h in [(390,844),(1280,900)]:
        for path in ["/","/jobs","/download","/ar","/ar/jobs","/nope","/jobs?job=00000000-0000-4000-8000-000000001001","/ar/jobs?job=00000000-0000-4000-8000-000000001003"]:
            pg=br.new_page(viewport={"width":w,"height":h}); pg.goto(B+path); pg.wait_for_load_state("networkidle")
            if "job=" in path: pg.wait_for_selector("dialog[open]"); pg.wait_for_timeout(600)
            pg.evaluate(axe)
            v=pg.evaluate("axe.run(document,{resultTypes:['violations']}).then(r=>r.violations.map(v=>v.id+' ['+v.impact+'] '+v.nodes.slice(0,3).map(n=>n.target.join(' ')).join(', ')))")
            for x in v: a11y.append(f"{w} {path}: {x}")
            pg.close()
    br.close()
print("axe violations:",len(a11y)); print("\n".join(a11y))
for r in results:
    if r[0]=="FAIL": print(*r)
print(sum(r[0]=="PASS" for r in results),"passed of",len(results))
print("console errors:",[e for e in errors if "404" not in e][:5])
print("screenshots:",S)
raise SystemExit(1 if a11y or any(r[0]=="FAIL" for r in results) else 0)
