def lum(h):
    h=h.lstrip('#');r,g,b=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    f=lambda c:c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
    return 0.2126*f(r)+0.7152*f(g)+0.0722*f(b)
def cr(a,b):
    la,lb=lum(a),lum(b)
    if la<lb: la,lb=lb,la
    return (la+0.05)/(lb+0.05)
L=dict(papel='#ECEDE7',hoja='#FAFAF6',hundido='#E1E2DB',tinta='#1A1C22',tinta2='#474B54',tinta3='#5F636C',regla='#C7C9BF',reglaFuerte='#858880',bermellon='#B3301B',azul='#23406B',seleccion='#D6DCE3')
D=dict(papel='#14161B',hoja='#1D2027',hundido='#0E1014',tinta='#ECEBE4',tinta2='#B7B9BF',tinta3='#989BA3',regla='#343842',reglaFuerte='#6F7382',bermellon='#FF8266',azul='#A3BDEB',seleccion='#2A3447')
for n,P in (('CLARO',L),('OSCURO',D)):
    print(n)
    for fg in ('tinta','tinta2','tinta3','bermellon','azul'):
        print(' ',fg,P[fg],' '.join(f"{bg}:{cr(P[fg],P[bg]):.2f}" for bg in ('papel','hoja','hundido','seleccion')))
    for fg in ('regla','reglaFuerte'):
        print(' ',fg,P[fg],' '.join(f"{bg}:{cr(P[fg],P[bg]):.2f}" for bg in ('papel','hoja')))
    for fg,bg in (('papel','tinta'),('hoja','tinta'),('hoja','bermellon'),('papel','bermellon'),('hoja','azul'),('papel','azul')):
        print('  inv',fg,'sobre',bg,f"{cr(P[fg],P[bg]):.2f}")
# icon
print('icono papel/bermellon', cr('#F4F2EA','#B3301B'), cr('#F4F2EA','#C4321C'))
