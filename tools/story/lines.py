# Sinh scripts/lines.gd từ file Word kịch bản. Dùng: python3 tools/story/lines.py <kich_ban.docx>
import docx, re, sys, json, os
d=docx.Document(sys.argv[1]); HERE=os.path.dirname(os.path.abspath(__file__))
WHO={"Fort","Kenza","Bucker","Renna","Mister V"}
# Vẻ mặt khác mặc định. Cột trong faces.png: Fort hiền/lo/cười, Kenza lạnh/nhìn/gắt, Bucker cáu/lúng túng/gắt, Renna cười/lặng/ngạc nhiên, Mister V chào/híp mắt/gằn
MOOD={1:"MD2-02 MD3-09 MD4-06 P0-09 P1-03 P1-05 P1-07 X1-04 X2-08 X3-06 X3-08 P3-02 P3-06 P4-03 KT-03 KT-05 KT-12 T2-19 T5-07 T5-14 CG-01 T3-09 T2-01 X3-10 "
 "MD3-06 MD3-12 MD3-15 MD4-07 X1-03 X1-08 X2-03 X2-05 P2-02 X3-02 P3-04 P3-09 X4-04 X4-06 P4-10 KT-13 KT-14 P1-18 P1-08 P2-19 P3-11 CG-02 CG-10 T1-03 T1-09 T2-16 T4-02 T4-04 "
 "MD4-05 P2-03 P2-09 X4-08 P1-15 X3-12 KT-04 CG-11 T2-20 "
 "P1-02 P1-04 P2-18 X2-04 P3-10 P3-12 X4-05 P4-02 CG-04 KT-10 MD3-10 MD4-02 MD4-11 P1-20 P2-20 P3-19 X1-09 CV-06 CV-07 CV-08 CV-13 "
 "MD3-14 KT-15",2:"MD2-09 MD2-12 X4-03 T1-05 T4-08 CG-09 "
 "T1-04 T1-06 T1-10 T1-13 T1-14 T2-02 T2-07 T2-12 T2-15 T2-18 T3-01 T3-02 T3-03 T3-04 T3-12 T3-13 T3-14 T4-06 T4-07 T5-04 T5-06 T5-08 T5-09 T5-13 CG-13 CG-14 "
 "MD2-08 T1-02 X3-04 X3-05 X3-07 X3-09 X3-11 T2-06 T2-10 T2-14 T3-07 T3-10 T5-03 T5-10 KT-06 KT-08 X1-02 X1-05 CG-03 "
 "P2-13 T1-08 T1-12 T2-04 T2-17 T3-08 T3-11 T4-09 T5-05 T5-12 CG-15 MD2-05 P3-03 "
 "MD3-08 P4-21 P4-22 CV-10 CV-11 CV-12 T5-15 KT-19 P2-21"}
mood={k:m for m,t in MOOD.items() for k in t.split()}
NOTE=re.compile(r"^(Chỉ hiển thị nếu đội đã nhặt Tài liệu \d\.|Chỉ hiện khi có người nhặt Phoenix Core lần đầu\.|Câu thay thế: chỉ dùng nếu[^.]*\.)\s*")
scenes={}; talk={}
for t in d.tables:
    for r in t.rows:
        c=[]; seen=set()
        for x in r.cells:
            if id(x._tc) in seen: continue
            seen.add(id(x._tc)); c.append([l.strip() for l in x.text.split("\n") if l.strip()])
        k=c[0][0] if c and c[0] else ""
        if not re.match(r"^(MD\d|P\d|X\d|T\d|KT|CG|CV)-\d\d$",k): continue
        if len(c)==4: talk[k]=[c[2][0],mood.get(k,0),c[3][0]]; continue
        who=c[1][0]; body=c[2]; act=""
        if who in WHO:
            say=[p for p in body if p.startswith("“")]; act=" ".join(p for p in body if not p.startswith("“")); act=NOTE.sub("",act); assert say,k; body=say
        elif who=="Dẫn chuyện": who="Back" if body[0].startswith("Trở lại phòng nghỉ") else ""
        elif who.startswith("Hồi ức"): who="Flash"
        elif who=="Màn hình": who="Screen"
        elif who=="Tài liệu": who="Doc"
        elif who=="Giọng lạ": who="Voice"
        else: raise SystemExit("lạ: %s %s"%(k,who))
        scenes.setdefault(k.split("-")[0],[]).append([k,who,mood.get(k,0),act,"\n".join(body)])
q=lambda s: json.dumps(s,ensure_ascii=False)
o=["class_name Lines","## Lời thoại Region 1. File này do tools/story/lines.py sinh ra từ file Word kịch bản, đừng sửa tay.",
"## SCENES: cảnh: [mã, ai, vẻ mặt, lời tả, câu]. Ai rỗng là lời dẫn. TALK: câu ngắn trong trận: [ai, vẻ mặt, câu].","const SCENES := {"]
for s,l in scenes.items(): o.append('\t"%s": ['%s); o+=["\t\t[%s],"%", ".join(q(x) for x in e) for e in l]; o.append("\t],")
o+=["}","const TALK := {"]+["\t%s: [%s],"%(q(k),", ".join(q(x) for x in v)) for k,v in talk.items()]+["}",""]
open(HERE+"/../../scripts/lines.gd","w").write("\n".join(o))
print({k:len(v) for k,v in scenes.items()},len(talk), "tổng",sum(map(len,scenes.values()))+len(talk)); print([k for k in mood if k not in talk and k not in {e[0] for l in scenes.values() for e in l}])
