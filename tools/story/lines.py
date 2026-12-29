# Sinh scripts/lines.gd từ file Word kịch bản. Dùng: python3 tools/story/lines.py <kich_ban_region_1.docx> <kich_ban_region_2.docx>
import docx, re, sys, json, os
docs=[docx.Document(p) for p in sys.argv[1:]]; HERE=os.path.dirname(os.path.abspath(__file__))
WHO={"Fort","Kenza","Bucker","Renna","Mister V"}
# Vẻ mặt khác mặc định. Cột trong faces.png: Fort hiền/lo/cười, Kenza lạnh/nhìn/gắt, Bucker cáu/lúng túng/gắt, Renna cười/lặng/ngạc nhiên, Mister V chào/híp mắt/gằn
MOOD={1:"MD2-02 MD3-09 MD4-06 MD3-06 MD3-12 MD3-15 MD4-07 MD4-05 MD3-10 MD4-02 MD4-11 MD3-14 "
 "P0-10 P1-02 P1-03 P1-04 P1-05 P1-07 P1-16 P1-20 P1-21 P1-24 P1-25 P1-26 P2-02 P2-03 P2-19 P2-23 P2-24 P3-02 P3-04 P3-07 P3-10 P3-11 P3-12 P3-13 P3-14 P4-02 P4-03 P4-10 P4-25 "
 "2P0-05 2P0-13 2P1-06 2P1-12 2P1-14 2P2-12 2P3-02 2P3-04 2P3-06 2P3-13 2P4-06 2P4-11 2P4-15 2P1-07 2X1-03 2X1-10 2X2-03 2X2-05 2X2-11 2X2-12 2X3-02 2X3-06 2X3-11 2X4-08 2X4-10 2X4-12 2V2-03 2V4-01 2V4-04 2V5-02 2V5-03 2V5-07 2BS-11 2KT-04 2KT-05 2KT-09 2KT-11 2KT-14 2KT-18 2KT-19 2KT-23 2T5-06 2T5-09 2T5-21 2T5-28 2T5-34 2T5-35 "
 "2T1-07 2T1-09 2T1-15 2T3-01 2T3-03 2T3-13 2T4-05 2T4-09 2CG-01 2CG-06 2CG-08 2CV-05 2CV-08 2CV-09 "
 "X1-03 X1-04 X1-09 X2-03 X2-04 X2-05 X2-08 X2-10 X3-02 X3-04 X3-08 X3-10 X3-12 X4-04 X4-05 X4-06 X4-09 V1-03 V2-03 V2-04 V3-02 V3-03 V4-01 V4-02 V4-03 "
 "BS-02 BS-03 BS-05 BS-07 BS-09 KT-03 KT-04 KT-05 KT-10 KT-12 KT-13 KT-14 KT-16 "
 "T1-03 T1-09 T2-01 T2-16 T2-19 T2-20 T3-09 T4-02 T4-04 T5-07 T5-14 CG-01 CG-02 CG-04 CG-10 CG-11 CG-16 CG-18 CV-05 CV-06 CV-07 CV-08 CV-13",
 2:"2P0-03 2P0-08 2P0-14 2P1-04 2P2-08 2P2-09 2P3-07 2P4-05 2P4-08 2P4-13 2X1-02 2X1-09 2X2-04 2X2-08 2X3-05 2X4-04 2V1-03 2V5-04 2V5-10 2BS-15 2KT-08 2KT-12 2KT-17 2T5-03 2T5-08 2T5-14 2T5-18 2T5-19 2T5-23 2T5-30 2T5-32 2T5-33 2T1-02 2T1-05 2T1-06 2T1-08 2T1-12 2T1-14 2T1-16 2T1-17 2T2-04 2T2-06 2T2-07 2T2-08 2T2-10 2T3-06 2T3-07 2T3-09 2T3-11 2T3-15 2T4-06 2T4-11 2T4-12 2CG-02 2CG-03 2CG-09 2CV-01 2CV-03 2CV-06 2CV-07 "
 "MD2-08 MD2-09 MD2-12 MD2-05 MD3-08 P1-08 P2-05 P3-03 P3-09 X1-02 X1-05 X1-07 X2-09 X3-03 X3-06 X3-07 X3-09 X3-11 X3-13 X4-03 X4-07 BS-19 KT-06 KT-08 KT-17 "
 "T1-02 T1-04 T1-05 T1-06 T1-08 T1-10 T1-12 T1-13 T1-14 T2-02 T2-04 T2-06 T2-07 T2-10 T2-12 T2-14 T2-15 T2-17 T2-18 T3-01 T3-02 T3-03 T3-04 T3-07 T3-08 T3-10 T3-11 T3-12 T3-13 T3-14 "
 "T4-06 T4-07 T4-08 T4-09 T5-03 T5-04 T5-05 T5-06 T5-08 T5-09 T5-10 T5-12 T5-13 T5-15 CG-03 CG-09 CG-13 CG-14 CG-15 CG-19 CV-10 CV-11 CV-12"}
mood={k:m for m,t in MOOD.items() for k in t.split()}
# Lời dặn người dựng cảnh, không phải lời tả trong game
NOTE=re.compile(r"^(Chỉ hiển thị nếu đội đã nhặt Tài liệu \d( và ít nhất một tài liệu trước đó)?\.|Chỉ hiển thị ngay sau câu trên\.|Chỉ hiện khi có người nhặt Phoenix Core lần đầu\.|Câu thay thế: chỉ dùng nếu[^.]*\.)\s*")
MINOR={"Ông lão","Gã buôn người","Gã vest trắng","Gã lính","Bà","Băng ghi âm"}   # vai phụ, không có chân dung
scenes={}; talk={}
for t in [t for d in docs for t in d.tables]:
    for r in t.rows:
        c=[]; seen=set()
        for x in r.cells:
            if id(x._tc) in seen: continue
            seen.add(id(x._tc)); c.append([l.strip() for l in x.text.split("\n") if l.strip()])
        k=c[0][0] if c and c[0] else ""
        if not re.match(r"^2?(MD\d|P\d|V\d|X\d|T\d|BS|KT|CG|CV)-\d\d$",k): continue
        if len(c)==4: talk[k]=[c[2][0],mood.get(k,0),c[3][0]]; continue
        who=c[1][0]; body=c[2]; act=""
        if who in WHO or who in MINOR:
            say=[p for p in body if p.startswith("“")]; act=" ".join(p for p in body if not p.startswith("“")); act=NOTE.sub("",act); assert say,k; body=say
        elif who=="Dẫn chuyện": who="Back" if body[0].startswith("Trở lại phòng nghỉ") else ""
        elif who.startswith("Hồi ức"): who="Flash"
        elif who=="Vết khắc": who="Carve"
        elif who=="Chữ lớn": who="Big"
        elif who in ("Hình ảnh","Âm thanh"):   # chỉ dẫn dựng cảnh: chỉ giữ số giây, hình nằm ở boss_intro.gd
            g=re.search(r"\((\d+) giây\)",body[0]); who="Shot"; act=g[1] if g else "1.5"; body=[""]
        elif who=="Tài liệu": who="Doc"
        elif who=="Giọng lạ": who="Voice"
        else: raise SystemExit("lạ: %s %s"%(k,who))
        scenes.setdefault(k.split("-")[0],[]).append([k,who,mood.get(k,0),act,"\n".join(body)])
q=lambda s: json.dumps(s,ensure_ascii=False)
o=["class_name Lines","## Lời thoại Region 1 và 2 (mã bắt đầu bằng số 2). File này do tools/story/lines.py sinh ra từ file Word kịch bản, đừng sửa tay.",
"## SCENES: cảnh: [mã, ai, vẻ mặt, lời tả, câu]. Ai rỗng là lời dẫn, Shot là đoạn chỉ có hình (lời tả là số giây). TALK: câu ngắn trong trận: [ai, vẻ mặt, câu].","const SCENES := {"]
for s,l in scenes.items(): o.append('\t"%s": ['%s); o+=["\t\t[%s],"%", ".join(q(x) for x in e) for e in l]; o.append("\t],")
o+=["}","const TALK := {"]+["\t%s: [%s],"%(q(k),", ".join(q(x) for x in v)) for k,v in talk.items()]+["}",""]
open(HERE+"/../../scripts/lines.gd","w").write("\n".join(o))
print({k:len(v) for k,v in scenes.items()},len(talk), "tổng",sum(map(len,scenes.values()))+len(talk)); print([k for k in mood if k not in talk and k not in {e[0] for l in scenes.values() for e in l}])
