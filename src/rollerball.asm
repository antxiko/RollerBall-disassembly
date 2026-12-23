; ==========================================================================
; Roller Ball - ROM de 16 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x08000


; ----------------------------------------------------------------------
; Etiquetas que no caen en ninguna posicion emitida del listado
; (destinos fuera del binario o dentro de una instruccion).
; ----------------------------------------------------------------------
L_8188:	equ 0x08188
L_8327:	equ 0x08327
L_83A3:	equ 0x083a3
L_895B:	equ 0x0895b
L_89D6:	equ 0x089d6
L_8DE4:	equ 0x08de4
L_9218:	equ 0x09218
L_9228:	equ 0x09228
L_9237:	equ 0x09237
L_93BF:	equ 0x093bf
L_950B:	equ 0x0950b
L_95A8:	equ 0x095a8
L_9DAC:	equ 0x09dac

; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l9df4h:	equ 0x09df4

; ----------------------------------------------------------------------
; DATOS cabecera: "AB" y la direccion de INIT, 0x8010
;   0x8000..0x8010  (16 bytes)
DATA_cabecera:
	defb 041h,042h	; 8000
	defw 08010h	; 8002  -> arranque
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 8004  ............

; ======================================================================
; CODIGO 0x8010..0x8463  (1107 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE Y BUCLE =====
; El juego: una mesa de pinball de cuatro pantallas de alto. La bola va por ella punto a punto, y la pantalla salta 20 filas cuando sale por arriba o por abajo.
; La memoria: C800-C9FF, los cuadrados de 0 a 255 (byte bajo y byte alto); CA00, arcotangentes; CB00, senos; CC00-CCAD, el calculo de los choques; CCAE, la bola corrida en sus ocho posturas; CD3E, los dos flippers; CD5B y CDD9, sus 21 posturas; CE57, los 256 dibujos de casilla; D657, el mapa de los choques, de 96 filas por 32; E257-E3AA, las variables; E3AB, la mesa que se ve; EEAB-EED1, el sonido.
; Los angulos van de 0 a 255 en una vuelta. Las velocidades son un byte con signo por eje, en 64 partes de punto por paso. Los puntos se guardan divididos entre diez: el ultimo cero se pinta siempre.
; ----------------------------------------------------------------------
arranque:		; INIT. No vuelve a la BIOS
	ld hl,0f300h		;8010   ; la pila
	ld sp,hl			;8013   ; desde F2FF hacia abajo
	call prepara		;8014   ; tablas, variables, SCREEN 2 y el gancho de la interrupcion
al_titulo:
	call titulo		;8017   ; el titulo, hasta que se pulsa un boton o pasan 900 cuadros
	ld (0e26eh),a		;801a   ; 0, partida; FF, demostracion
	jp m,empieza		;801d   ; nadie ha pulsado: a la demostracion
	call titulo_limpio		;8020   ; la pantalla del titulo sin los creditos
al_menu:
	call menu		;8023   ; jugadores y nivel
	jp m,al_titulo		;8026   ; nadie elige: al titulo
	xor a			;8029
	ld (0e26eh),a		;802a   ; 0: se juega de verdad
empieza:
	call prepara_mesa		;802d   ; prepara la mesa, los marcadores y la primera bola
bucle:		; Una vuelta por cuadro
	call mueve_bola		;8030   ; la bola: de tres a siete pasos segun el nivel
	ld hl,0cc8dh		;8033   ; cuenta atras desde que se pierde la bola
	ld a,(hl)			;8036   ; la cuenta
	and a			;8037   ; en juego
	jr z,sigue_bucle		;8038   ; nada que contar
	cp 055h		;803a   ; a los 35 cuadros de perderla
	jr nz,L_8047		;803c
	xor a			;803e   ; el aviso, quitado
	ld (0e283h),a		;803f   ; el aviso
	push hl			;8042   ; a salvo: sonar gasta HL
	call suena		;8043   ; calla todo
	pop hl			;8046
L_8047:
	dec (hl)			;8047   ; uno menos
	jr z,bola_perdida		;8048   ; a los 120: fin de la bola
sigue_bucle:
	call relojes		;804a   ; los relojes de la mesa
	call pausa_y_copia		;804d   ; STOP para el juego, y la trampa contra las copias
	ld a,(0e26eh)		;8050   ; jugando?
	and a			;8053
	jr z,espera_cuadro		;8054   ; si
	call botones		;8056   ; en la demostracion, cualquier boton
	jp m,espera_cuadro		;8059   ; ninguno
	call pantalla_titulo		;805c   ; la pantalla del titulo, y al menu
	jr al_menu		;805f
espera_cuadro:
	call cuadro_bola		;8061   ; espera a la interrupcion y pone la bola
	jr bucle		;8064   ; la vuelta siguiente
bola_perdida:
	call fin_de_bola		;8066   ; cuenta el bono y pasa el turno
	and a			;8069   ; 0: se ha acabado
	jr z,al_titulo		;806a
	call mesa_nueva		;806c   ; otra bola: la mesa, como nueva
	jr bucle		;806f   ; y sigue la partida
mueve_bola:		; Los pasos de la bola en este cuadro
	ld a,(0e26eh)		;8071   ; FF en la demostracion
	inc a			;8074
	ld a,004h		;8075   ; cuatro pasos
	jr z,mueve_pon_pasos		;8077
	ld a,(0e270h)		;8079   ; el nivel, de 0 a 3
	cp 003h		;807c   ; PRO?
	jr nz,mueve_pasos		;807e
	inc a			;8080   ; uno mas para PRO
mueve_pasos:
	add a,003h		;8081   ; tres, cuatro, cinco o siete
mueve_pon_pasos:
	ld (0cc85h),a		;8083   ; los pasos que faltan en este cuadro

; ----------------------------------------------------------------------
; ===== UN PASO DE LA BOLA =====
; ----------------------------------------------------------------------
paso_bola:
	ld hl,0ccadh		;8086   ; la bola, retenida en un hoyo?
	ld a,(hl)			;8089   ; los cuadros que le faltan
	and a			;808a
	jr z,paso_avanza		;808b   ; no
	ld a,(0cc85h)		;808d   ; se cuenta un cuadro, no un paso
	cp 001h		;8090   ; solo en el ultimo
	jp nz,paso_flippers		;8092
	dec (hl)			;8095   ; un cuadro menos
	jp nz,paso_flippers		;8096   ; todavia presa
	call suelta		;8099   ; sale disparada
paso_avanza:
	call bola_a_siguiente		;809c   ; E257 y E259: columna y alto, con 8 bits de fraccion
	call velocidad_lee		;809f   ; L, velocidad de lado; E, de alto
	ld a,l			;80a2   ; el signo
	rla			;80a3   ; 0 o FF, segun el signo
	sbc a,a			;80a4
	ld h,a			;80a5
	ld a,e			;80a6   ; lo mismo con el alto
	rla			;80a7
	sbc a,a			;80a8
	ld d,a			;80a9   ; velocidad por cuatro: 64 es un punto
	add hl,hl			;80aa   ; por dos
	add hl,hl			;80ab   ; y por cuatro
	ld bc,(0e257h)		;80ac   ; mas donde estaba
	add hl,bc			;80b0   ; sumado a la posicion
	ld (0e257h),hl		;80b1   ; la nueva columna
	ex de,hl			;80b4
	add hl,hl			;80b5   ; lo mismo con el alto
	add hl,hl			;80b6   ; por cuatro
	ld bc,(0e259h)		;80b7   ; el alto siguiente, con fraccion
	add hl,bc			;80bb   ; y sumado
	ld (0e259h),hl		;80bc   ; el nuevo alto
	ex de,hl			;80bf
	xor a			;80c0
	ld (0cc87h),a		;80c1   ; cuantas veces ha vuelto al mismo punto
	ld a,h			;80c4   ; el byte alto: el punto
	ld (0cc88h),a		;80c5   ; donde queda, para comparar
	ld a,d			;80c8   ; y el del alto
	ld (0cc89h),a		;80c9   ; el alto del que salio
	call siguiente_a_bola		;80cc   ; y ya esta alli
paso_choques:
	call contactos		;80cf   ; los puntos de la bola que tocan algo
paso_contacto:
	ld hl,0cc8ah		;80d2   ; de uno en uno, desde el ultimo
	dec (hl)			;80d5   ; cada uno se mira una vez
	jp m,paso_resto		;80d6   ; no queda ninguno
	call pared		;80d9   ; en que angulo esta la pared
	jr nc,paso_rebote		;80dc   ; es una pared: rebote
	ld a,(0cc87h)		;80de   ; estaba metida: se ha apartado un punto
	and a			;80e1
	jr nz,paso_resto		;80e2   ; ya ha vuelto una vez: basta
	ld a,(0cc88h)		;80e4   ; ha vuelto al punto de partida?
	cp l			;80e7
	jr nz,paso_choques		;80e8   ; no: se miran otra vez los contactos
	ld a,(0cc89h)		;80ea   ; el alto del que salio
	cp e			;80ed
	jr nz,paso_choques		;80ee
	ld hl,0cc87h		;80f0   ; apunta que ha dado la vuelta
	inc (hl)			;80f3
	jr paso_choques		;80f4   ; desde el principio, con la bola movida
paso_rebote:
	call rebota		;80f6   ; el rebote, y lo que haya tocado
	jr nc,paso_contacto		;80f9   ; ha rebotado: queda otro contacto?
paso_resto:
	call flippers		;80fb   ; los flippers
	call zonas		;80fe   ; las zonas: pasillos, hoyos y molinetes
	ld hl,0cc8ch		;8101   ; la gravedad, cada tres pasos
	dec (hl)			;8104   ; un paso menos
	jr nz,paso_salida		;8105
	ld (hl),003h		;8107   ; otros tres
	call velocidad_lee		;8109   ; una unidad mas hacia abajo
	inc e			;810c   ; mas uno: hacia abajo
	jp m,paso_pon_velocidad		;810d   ; subiendo, sin tope
	ld a,03fh		;8110   ; bajando, 63 como mucho: un punto por paso
	cp e			;8112
	jr nc,paso_pon_velocidad		;8113
	ld e,a			;8115   ; el tope
paso_pon_velocidad:
	call velocidad_pon		;8116   ; la nueva velocidad
paso_salida:
	call bola_lee		;8119   ; se sale de la pantalla?
	ld a,e			;811c   ; el alto
	cp 0bbh		;811d   ; 187: por abajo
	jr nc,paso_abajo		;811f
	cp 005h		;8121   ; menos de 5: por arriba
	call c,pantalla_sube		;8123   ; sube una pantalla
	jr paso_flippers		;8126
paso_abajo:
	ld a,(0cc8bh)		;8128   ; la de mas abajo?
	cp 003h		;812b
	jr c,paso_baja		;812d   ; no: baja una pantalla
	ld a,e			;812f   ; el alto, otra vez
	cp 0c6h		;8130   ; 198 o mas: perdida
	jr c,paso_flippers		;8132
	ld hl,0cc8dh		;8134   ; ya se estaba contando?
	ld a,(hl)			;8137   ; 0: aun no
	and a			;8138
	jr nz,paso_flippers		;8139   ; ya se cuenta
	ld (hl),078h		;813b   ; 120 cuadros
	ld l,a			;813d   ; y la bola se queda quieta
	ld e,a			;813e   ; sin velocidad
	call velocidad_pon		;813f   ; la nueva velocidad
	jr paso_flippers		;8142   ; y sigue en la pantalla
paso_baja:
	call pantalla_baja		;8144
paso_flippers:
	call mueve_flippers		;8147   ; los flippers suben o bajan
	ld hl,0cc85h		;814a   ; otro paso
	dec (hl)			;814d   ; uno menos
	jp nz,paso_bola		;814e
	ret			;8151   ; los del cuadro, hechos

; ----------------------------------------------------------------------
; ===== LAS ZONAS =====
; ----------------------------------------------------------------------
zonas:		; Mira si la bola pasa por uno de los sitios marcados de esta pantalla (0x8C9E), y llama a su rutina
	xor a			;8152   ; CC8E dira si esta en alguno
	ld (0cc8eh),a		;8153   ; esta en una zona?
	call bola_lee		;8156   ; D, columna; E, alto
	ld d,l			;8159   ; la columna, a salvo
	ld hl,(0ccabh)		;815a   ; la lista de esta pantalla
zonas_banda:
	ld a,e			;815d   ; por encima de la primera banda?
	cp (hl)			;815e   ; el alto en que empieza
	inc hl			;815f
	jr c,zonas_fin		;8160   ; las bandas van en orden: ya no hay mas
	cp (hl)			;8162   ; por debajo de su final?
	inc hl			;8163
	jr nc,$+36		;8164   ; si: a 8188, en medio de `cp 23`, que es un inc hl
	ld a,d			;8166   ; dentro: ahora, la columna
	ld bc,00000h		;8167   ; BC contara el tramo
	push de			;816a   ; el alto se conserva
	ld e,(hl)			;816b   ; la lista de columnas
	inc hl			;816c
	ld d,(hl)			;816d
	push hl			;816e   ; y por donde va la lista
	ex de,hl			;816f
zonas_tramo:
	ld d,(hl)			;8170   ; el limite de este tramo
	inc d			;8171   ; FF: no hay mas
	jr z,zonas_sigue		;8172
	dec d			;8174   ; el limite, como estaba
	inc hl			;8175
	cp d			;8176   ; antes de este limite?
	jr c,zonas_dentro		;8177
	inc c			;8179   ; el tramo siguiente
	inc hl			;817a   ; los dos bytes de la rutina
	inc hl			;817b
	jr zonas_tramo		;817c
zonas_dentro:
	ld a,(hl)			;817e   ; su rutina
	inc hl			;817f
	ld h,(hl)			;8180   ; la direccion entera
	ld l,a			;8181
	call salta_hl		;8182   ; con el numero de tramo en BC
zonas_sigue:
	pop hl			;8185
	pop de			;8186
	cp 023h		;8187   ; `inc hl` esta dentro de este cp (0x8188): se salta el puntero de la banda
	inc hl			;8189   ; la banda siguiente
	jr zonas_banda		;818a
zonas_fin:
	ld a,(0cc8eh)		;818c   ; para el paso siguiente: estaba en alguna zona?
	ld (0cc8fh),a		;818f   ; lo de este paso, para el que viene
	ret			;8192
salta_hl:
	jp (hl)			;8193
una_vez:		; La llaman todas las zonas al entrar: deja seguir solo la primera vez que la bola pisa la zona
	ld a,0ffh		;8194   ; esta en una zona
	ld (0cc8eh),a		;8196   ; esta en una zona?
	ld a,(0cc8fh)		;8199   ; y en el paso anterior?
	and a			;819c
	ret z			;819d   ; acaba de entrar: la rutina sigue
	inc sp			;819e   ; ya estaba: quita la vuelta y sale de la rutina que llama
	inc sp			;819f
	ret			;81a0

; ----------------------------------------------------------------------
; ===== LOS CONTACTOS =====
; La bola es un circulo de 9 por 9 puntos con 20 en el borde, numerados en redondo. Se comparan los dibujos de las casillas de debajo con el borde de la bola; cada tramo seguido de puntos que coinciden es un contacto, y cuenta el de en medio.
; ----------------------------------------------------------------------
contactos:		; Deja en CC8A cuantos hay, y de cada uno el punto del borde (CC5D), la casilla (CC67) y donde esta en el mapa (CC71, CC7B)
	xor a			;81a1
	ld hl,0cc3dh		;81a2   ; la ventana, en blanco: dos columnas de 16 bytes
	ld de,0cc3eh		;81a5   ; la ventana, un byte mas alla
	ld bc,0001fh		;81a8
	ld (hl),a			;81ab
	ldir		;81ac
	ex af,af'			;81ae   ; el acarreo de AF' dira si hay algo que tocar
	call bola_lee		;81af   ; la bola es su centro
	ld a,l			;81b2   ; la esquina: cuatro puntos menos
	sub 004h		;81b3
	ld l,a			;81b5
	ld a,e			;81b6
	sub 004h		;81b7   ; y cuatro mas arriba
	ld e,a			;81b9
	call donde		;81ba   ; su casilla en el mapa
	ld (0cca3h),hl		;81bd   ; de las cuatro casillas, la primera
	push hl			;81c0
	pop ix		;81c1   ; en IX, las cuatro casillas
	ld de,0cc3dh		;81c3   ; la ventana de casillas
	ld a,(hl)			;81c6
	call dibujo_copia		;81c7   ; el dibujo de cada una, a la ventana
	ld a,(ix+020h)		;81ca   ; la de debajo
	call dibujo_copia		;81cd   ; a la ventana
	ld a,(ix+001h)		;81d0   ; la de al lado
	call dibujo_copia		;81d3   ; a la ventana
	ld a,(ix+021h)		;81d6   ; la otra
	call dibujo_copia		;81d9   ; a la ventana
	ld a,(0cc90h)		;81dc   ; cuantos puntos entra en la casilla
	ld c,a			;81df   ; y la columna
	ld b,000h		;81e0
	ld hl,08af4h		;81e2   ; cada postura son 18 bytes
	add hl,bc			;81e5   ; 18 por los puntos que entra
	ld c,(hl)			;81e6
	ld hl,0ccaeh		;81e7   ; la bola ya corrida
	add hl,bc			;81ea
	ex de,hl			;81eb
	ld a,(0cc91h)		;81ec   ; y cuantas filas
	add a,03dh		;81ef   ; la ventana, desde esa fila
	ld l,a			;81f1
	ld h,0cch		;81f2
	push hl			;81f4   ; a salvo, para la segunda pasada
	xor a			;81f5
	ex af,af'			;81f6   ; las cuatro casillas estan vacias?
	jr nc,contactos_hay		;81f7   ; si: ni mirarlo
	ld c,002h		;81f9   ; dos columnas
contactos_columna:
	ld b,009h		;81fb   ; nueve filas
contactos_fila:
	ld a,(de)			;81fd   ; el borde de la bola y la pared
	and (hl)			;81fe
	ld (hl),a			;81ff
	jr z,contactos_fila_mas		;8200
	ex af,af'			;8202   ; hay puntos en comun
contactos_fila_mas:
	inc de			;8203   ; la fila siguiente
	inc l			;8204
	djnz contactos_fila		;8205
	ld a,l			;8207   ; a la otra columna de la ventana
	add a,007h		;8208
	ld l,a			;820a
	dec c			;820b   ; dos veces
	jr nz,contactos_columna		;820c
contactos_hay:
	pop de			;820e
	ex af,af'			;820f   ; si no ha quedado ninguno
	jp z,contactos_cuantos		;8210   ; nada que tocar: cero
	xor a			;8213
	ld bc,0cc28h		;8214   ; el corro, a cero: dos vueltas de 20 puntos
contactos_limpia:
	ld (bc),a			;8217
	dec c			;8218
	jp p,contactos_limpia		;8219   ; 41 bytes
	ld a,e			;821c   ; de abajo arriba
	add a,008h		;821d   ; la ultima fila de la bola
	ld e,a			;821f
	ld b,009h		;8220   ; nueve filas
contactos_busca:
	ld a,(de)			;8222   ; los 16 puntos de la fila
	ld h,a			;8223   ; columna izquierda
	ld a,e			;8224
	add a,010h		;8225   ; la misma fila, en la otra columna: 16 bytes mas alla
	ld e,a			;8227
	ld a,(de)			;8228
	ld l,a			;8229   ; columna derecha
	ld a,e			;822a
	sub 011h		;822b   ; y la fila de encima, para luego
	ld e,a			;822d
	ld c,0ffh		;822e   ; C, la columna
contactos_punto:
	inc c			;8230
	ld a,l			;8231   ; los 16 puntos
	or h			;8232
	jr z,contactos_otra_fila		;8233   ; no queda ninguno en la fila
	ld a,h			;8235   ; el byte izquierdo, agotado?
	and a			;8236
	jr nz,contactos_corre		;8237
	ld h,l			;8239   ; el derecho
	ld l,a			;823a
	ld a,c			;823b   ; ocho columnas mas
	add a,008h		;823c
	ld c,a			;823e
contactos_corre:
	add hl,hl			;823f   ; el siguiente punto
	jp nc,contactos_punto		;8240   ; hueco: al siguiente
	push bc			;8243   ; a que numero del borde corresponde
	exx			;8244   ; B, la fila; C, la columna, tambien aqui
	pop bc			;8245
	ld e,b			;8246
	ld d,000h		;8247
	ld hl,08a89h		;8249   ; donde empieza la lista de esa fila
	add hl,de			;824c
	ld e,(hl)			;824d
	ld hl,08a93h		;824e   ; columna, numero de punto
	add hl,de			;8251
	ld a,(0cc90h)		;8252   ; la columna, contada desde la bola
	neg		;8255   ; lo que entra, en negativo
	add a,c			;8257
contactos_lista:
	cp (hl)			;8258
	jr z,contactos_numero		;8259
	inc hl			;825b   ; no es esta: la siguiente
	inc hl			;825c
	jr contactos_lista		;825d
contactos_numero:
	inc hl			;825f   ; el numero, de 0 a 19
	ld e,(hl)			;8260
	ld ix,0cc00h		;8261   ; su sitio en el corro
	add ix,de		;8265
	ld a,(0cc91h)		;8267   ; en cual de las cuatro casillas cae
	add a,b			;826a
	dec a			;826b   ; de 0 a 7, la de arriba
	and 008h		;826c
	rlca			;826e   ; 0 o 32
	rlca			;826f
	ld e,a			;8270
	ld a,c			;8271   ; la columna, entre ocho
	rrca			;8272
	rrca			;8273
	rrca			;8274   ; la derecha: una mas
	and 001h		;8275
	add a,e			;8277
	ld (ix+029h),a		;8278   ; apuntado
	ld e,a			;827b
	ld hl,(0cca3h)		;827c   ; la casilla
	add hl,de			;827f
	ld a,(hl)			;8280
	ld (ix+000h),a		;8281   ; en el corro
	ld (ix+014h),a		;8284   ; y en la segunda vuelta, para los tramos que pasan por el cero
	exx			;8287
	jp contactos_punto		;8288   ; los demas puntos de la fila
contactos_otra_fila:
	djnz contactos_busca		;828b   ; las nueve
	xor a			;828d
	ld b,a			;828e
	ex af,af'			;828f   ; cero contactos
	ld de,0cc00h		;8290   ; ahora, los tramos seguidos del corro
	ld ix,0cc5dh		;8293   ; aqui se dejan los contactos
contactos_tramo:
	ld a,(de)			;8297
	and a			;8298   ; toca en este punto?
	jr nz,contactos_empieza		;8299
contactos_tramo_mas:
	inc e			;829b
	ld a,e			;829c
	cp 014h		;829d   ; veinte puntos
	jr c,contactos_tramo		;829f   ; ya estan los 20
	jr contactos_fin		;82a1
contactos_empieza:
	ld c,e			;82a3   ; el primero del tramo
contactos_sigue:
	inc e			;82a4
	ld a,(de)			;82a5
	and a			;82a6   ; el siguiente tambien toca
	jr nz,contactos_sigue		;82a7   ; mientras haya
	ld a,e			;82a9   ; el de en medio
	add a,c			;82aa
	rra			;82ab
contactos_vuelta:
	cp 014h		;82ac   ; entre 0 y 19
	jr c,contactos_apunta		;82ae   ; ya esta en la vuelta
	sub 014h		;82b0   ; veinte menos
	jr contactos_vuelta		;82b2
contactos_apunta:
	ld c,a			;82b4
	ld a,e			;82b5   ; el tramo pasa de la vuelta?
	cp 015h		;82b6
	jr c,contactos_guarda		;82b8
	ld ix,0cc5dh		;82ba   ; entonces es el mismo que el primero: se cambia
contactos_guarda:
	ld (ix+000h),c		;82be   ; el punto del borde
	ld l,c			;82c1
	ld h,0cch		;82c2
	ld a,(hl)			;82c4   ; que casilla ha tocado
	ld (ix+00ah),a		;82c5   ; la casilla
	ld a,l			;82c8
	add a,029h		;82c9   ; 29 mas alla esta su casilla
	ld l,a			;82cb
	ld c,(hl)			;82cc
	ld hl,(0cca3h)		;82cd   ; y donde esta en el mapa
	add hl,bc			;82d0
	ld (ix+014h),l		;82d1   ; el byte bajo
	ld (ix+01eh),h		;82d4   ; y el alto
	ld a,e			;82d7   ; daba la vuelta: no hay mas
	cp 015h		;82d8
	jr nc,contactos_fin		;82da
	inc ix		;82dc   ; sitio para otro contacto
	ex af,af'			;82de
	inc a			;82df   ; un contacto mas
	ex af,af'			;82e0
	jr contactos_tramo_mas		;82e1
contactos_fin:
	ex af,af'			;82e3
contactos_cuantos:
	ld (0cc8ah),a		;82e4   ; el contacto que toca
	ret			;82e7

; ----------------------------------------------------------------------
; ===== EN QUE ANGULO ESTA LA PARED =====
; ----------------------------------------------------------------------
pared:		; El contacto CC8A: en CC94, la direccion de la pared, con la bola a su izquierda. Con acarreo, la bola estaba metida y se ha apartado un punto
	ld a,(0cc8ah)		;82e8   ; el punto del borde
	add a,05dh		;82eb   ; la lista de CC5D
	ld l,a			;82ed
	ld h,0cch		;82ee
	ld a,(hl)			;82f0
	ld c,a			;82f1   ; el punto, de 0 a 19
	ld b,000h		;82f2
	ld (0cca5h),bc		;82f4   ; guardado
	ld hl,08abbh		;82f8   ; hacia que lado se tantea: 0-3
	add hl,bc			;82fb
	ld a,(hl)			;82fc
	ld (0cc92h),a		;82fd   ; el lado de la pared
	ex af,af'			;8300
	call bola_lee		;8301   ; el centro de la bola
	ld a,l			;8304
	ld hl,08acfh		;8305   ; mas el coseno de ese punto
	add hl,bc			;8308
	add a,(hl)			;8309
	ld d,a			;830a   ; el punto tocado: columna
	ld (0e25fh),a		;830b   ; el punto tocado, columna
	ld a,e			;830e
	ld hl,08ad4h		;830f   ; y el seno
	add hl,bc			;8312
	add a,(hl)			;8313
	ld (0e261h),a		;8314   ; alto
	ld e,a			;8317
	ld l,d			;8318
	ex af,af'			;8319   ; el lado
	ld b,a			;831a
	and 001h		;831b   ; +1 o -1
	add a,a			;831d
	dec a			;831e   ; 0 y 1 pasan a -1 y +1
	srl b		;831f   ; que eje?
	jr z,$+6		;8321   ; lados 0 y 1: a 8327, `add a,e` y `ld e,a` escondidos en el ld bc: un punto mas en alto
	add a,l			;8323   ; lados 2 y 3: un punto mas en columna
	ld l,a			;8324
	ld a,e			;8325
	ld bc,05f83h		;8326   ; no carga nada: es el paso por encima de 0x8327
	ld (0e25dh),a		;8329   ; el punto de mas alla
	ld (0e25bh),hl		;832c   ; el punto de mas alla, columna
	call donde		;832f   ; su casilla
	ld a,(hl)			;8332
	call dibujo_fila		;8333   ; la fila del dibujo
	ld b,(hl)			;8336
	ld a,(0cc90h)		;8337   ; y el bit
	ld e,a			;833a
	ld hl,08aech		;833b
	add hl,de			;833e   ; la mascara de esa columna
	ld a,(hl)			;833f
	and b			;8340   ; tambien hay pared?
	jr nz,aparta		;8341   ; si: esta metida
	ld a,(0cc92h)		;8343   ; la pendiente, mirando a los dos lados
	ld (0cc93h),a		;8346   ; hacia donde se cuenta
	call cuenta_borde		;8349   ; cuantos puntos seguidos hay hacia uno
	push de			;834c
	ld hl,0cc93h		;834d   ; hacia donde se cuenta
	ld a,(hl)			;8350
	xor 001h		;8351   ; el lado contrario
	ld (hl),a			;8353
	call cuenta_borde		;8354   ; y hacia el otro
	pop bc			;8357
	ld a,b			;8358   ; acaban igual los dos?
	cp d			;8359   ; si: es plana
	jr z,pared_base		;835a
	ld a,c			;835c   ; los puntos de los dos lados
	add a,e			;835d   ; sumados
	sub 002h		;835e
	ld e,a			;8360
	cp 010h		;8361   ; mas de 16: casi plana
	ld a,002h		;8363
	jr nc,pared_signo		;8365
	ld d,000h		;8367   ; el angulo de una pendiente de tantos puntos
	ld hl,08b0eh		;8369
	add hl,de			;836c   ; en la tabla
	ld a,(hl)			;836d
pared_signo:
	dec b			;836e   ; hacia que lado cae
	jr z,pared_base		;836f
	neg		;8371   ; al reves
pared_base:
	ld hl,0cc92h		;8373   ; el lado
	ld e,(hl)			;8376
	ld hl,08ae8h		;8377   ; el angulo de la pared recta de ese lado. Fallo del juego: si se llega aqui sin pasar por 8367, D no es 0 cuando el segundo lado acaba en pared, y se lee 256 bytes mas alla, en la tabla de 8BDD
	add hl,de			;837a
	add a,(hl)			;837b   ; mas la pendiente
	jr nz,pared_pon		;837c   ; cero no se usa: 1 o FF, segun la velocidad
	call velocidad_lee		;837e   ; hacia donde iba
	ld a,l			;8381
	and a			;8382   ; parada, 1
	ld a,001h		;8383
	jp m,pared_pon		;8385
	jr z,pared_pon		;8388
	ld a,0ffh		;838a   ; y a la derecha, FF
pared_pon:
	ld (0cc94h),a		;838c   ; la direccion de la pared
	and a			;838f
	ret			;8390
aparta:		; La bola, un punto hacia fuera de la pared
	call bola_lee		;8391   ; donde esta
	ld a,(0cc92h)		;8394   ; hacia el lado del que se tanteaba
	ld b,a			;8397
	and 001h		;8398   ; 0 y 1 pasan a -1 y +1
	add a,a			;839a
	dec a			;839b
	srl b		;839c
	jr z,$+5		;839e   ; lados 0 y 1: a 83A3, otra vez dentro del ld bc, en alto
	add a,l			;83a0
	ld l,a			;83a1
	ld bc,05f83h		;83a2
	call bola_pon		;83a5   ; un punto mas alla
	scf			;83a8   ; acarreo: hay que volver a mirar
	ret			;83a9

; ----------------------------------------------------------------------
; ===== EL REBOTE =====
; La velocidad se parte en dos: la que va contra la pared y la que va a lo largo. La primera vuelve a la mitad, o reforzada si es un boton o una goma; la segunda se queda igual.
; ----------------------------------------------------------------------
rebota:		; Con acarreo, no hay rebote y se acaba el paso
	ld de,(0cca5h)		;83aa   ; el punto del borde
	ld hl,08b1eh		;83ae   ; el angulo minimo que cabe en ese punto
	add hl,de			;83b1
	ld a,(0cc94h)		;83b2   ; la direccion de la pared
	sub (hl)			;83b5   ; menos: no puede ser
	jp m,rebota_recta		;83b6
	ld hl,08b32h		;83b9   ; y el margen
	add hl,de			;83bc
	cp (hl)			;83bd
	jr c,rebota_choca		;83be   ; cabe
rebota_recta:
	ld hl,08b46h		;83c0   ; no cabe: el angulo que toca a ese punto
	add hl,de			;83c3
	ld a,(hl)			;83c4   ; el angulo de siempre
	ld (0cc94h),a		;83c5   ; la direccion de la pared
rebota_choca:
	xor a			;83c8   ; no es un flipper
	ld (0cc95h),a		;83c9   ; 0, pared; 1, pala; 2, punta; 3, punta en marcha
	call incidencia		;83cc   ; la bola va contra la pared?
	ret c			;83cf   ; no
	call choca		;83d0   ; el rebote, segun la casilla que ha tocado
	ret c			;83d3   ; la rutina de la casilla no quiere rebote
limita:		; L y E, a 63 como mucho en cada sentido, y a la velocidad de la bola
	ld a,l			;83d4   ; de lado
	and a			;83d5
	jp m,limita_izq		;83d6
	cp 03fh		;83d9   ; a la derecha
	jr c,limita_alto		;83db
	ld l,03fh		;83dd   ; un punto por paso
	jr limita_alto		;83df
limita_izq:
	cp 0c1h		;83e1   ; a la izquierda
	jr nc,limita_alto		;83e3
	ld l,0c1h		;83e5
limita_alto:
	ld a,e			;83e7   ; de alto
	and a			;83e8
	jp m,limita_sube		;83e9
	cp 03fh		;83ec   ; hacia abajo
	jr c,limita_pon		;83ee
	ld e,03fh		;83f0
	jr limita_pon		;83f2
limita_sube:
	cp 0c1h		;83f4   ; hacia arriba
	jr nc,limita_pon		;83f6
	ld e,0c1h		;83f8
limita_pon:
	call velocidad_pon		;83fa   ; la nueva velocidad
	and a			;83fd   ; sin acarreo
	ret			;83fe
incidencia:		; En CC97, el angulo con que la bola va contra la pared, y en CC98 su velocidad. Con acarreo, no hay nada que rebotar
	call velocidad_lee		;83ff   ; la velocidad
	ld h,e			;8402
	push hl			;8403   ; a salvo
	call angulo		;8404   ; hacia donde va
	ld (0cc96h),a		;8407   ; hacia donde va la bola
	ld c,a			;840a
	ld a,(0cc94h)		;840b   ; la pared
	sub c			;840e   ; la diferencia
	pop hl			;840f   ; otra vez
	ld e,h			;8410
	jp z,aparta		;8411   ; paralela: solo se aparta
	ld (0cc97h),a		;8414   ; el angulo contra la pared
	jp m,aparta		;8417   ; de 128 en adelante, se aleja
	call modulo		;841a   ; la velocidad, sin direccion
	ld (0cc98h),a		;841d   ; la velocidad
	cp 007h		;8420   ; 7 o mas: rebota
	ret nc			;8422
	ld a,(0cc95h)		;8423   ; un flipper en marcha?
	cp 003h		;8426   ; al reves: con 3, acarreo quitado y sigue; con menos, acarreo puesto
	ccf			;8428   ; el flipper que se mueve golpea igual
	ret c			;8429
	ld a,(0cc94h)		;842a   ; la bola va despacio: que no se pare en un sitio llano
	cp 0e1h		;842d   ; suelo casi llano que cae a la derecha
	jr c,incidencia_llano		;842f
	ld l,003h		;8431   ; empujoncito a la derecha
	jr incidencia_empuja		;8433
incidencia_llano:
	cp 020h		;8435
	ret nc			;8437   ; cuesta de sobra: rebota
	ld l,0fdh		;8438   ; empujoncito a la izquierda
incidencia_empuja:
	ld e,0fbh		;843a   ; y cinco hacia arriba
	call velocidad_pon		;843c   ; la nueva velocidad
	ld a,(0cc8bh)		;843f   ; la pantalla de abajo?
	cp 003h		;8442
	jp nz,aparta		;8444
	call bola_lee		;8447   ; y a la derecha del todo?
	ld a,l			;844a
	cp 0a6h		;844b   ; columna 166: el carril de lanzar
	jp c,aparta		;844d
	ld l,0abh		;8450   ; derecha contra el muelle
	call bola_pon		;8452   ; ahi se queda
	call muelle		;8455   ; el muelle: espera a que lo suelten
	ld e,a			;8458   ; la velocidad de salida
	ld l,000h		;8459
	call velocidad_pon		;845b   ; la nueva velocidad
	call bola_lee		;845e   ; y no sigue con el rebote
	scf			;8461
	ret			;8462

; ----------------------------------------------------------------------
; DATOS sobra_1: `and a` y `ret`: nadie salta aqui
;   0x8463..0x8465  (2 bytes)
DATA_sobra_1:
	defb 0a7h,0c9h	; 8463

; ======================================================================
; CODIGO 0x8465..0x87d1  (876 bytes)
; ======================================================================


descompone:		; CC99, la velocidad contra la pared; CC9A, a lo largo; CC9B y CC9C, hacia donde va cada una
	ld a,(0cc98h)		;8465   ; la velocidad
descompone_a:
	ld hl,(0cc97h)		;8468   ; el seno del angulo
	ld h,0cbh		;846b
	ld e,(hl)			;846d
	call por		;846e   ; por la velocidad
	ld (0cc99h),a		;8471   ; la parte contra la pared
	push af			;8474
	ld a,(0cc97h)		;8475   ; y el coseno, un cuarto de vuelta mas alla
	add a,040h		;8478
	ld l,a			;847a
	ld h,0cbh		;847b   ; el del cuarto de vuelta
	ld e,(hl)			;847d
	ld a,(0cc98h)		;847e   ; la velocidad
	call por		;8481   ; la otra parte
	ld (0cc9ah),a		;8484   ; la parte a lo largo
	pop af			;8487
	ld l,a			;8488
	ld a,(0cc94h)		;8489   ; la pared
	ld c,a			;848c
	add a,040h		;848d   ; perpendicular: hacia fuera
	ld (0cc9bh),a		;848f   ; hacia fuera de la pared
	ld a,(0cc97h)		;8492   ; de frente o de espaldas?
	add a,040h		;8495
	cp 080h		;8497   ; pasa de media vuelta?
	ld a,c			;8499
	jr c,descompone_pon		;849a
	add a,080h		;849c   ; media vuelta
descompone_pon:
	ld (0cc9ch),a		;849e   ; a lo largo de la pared
	ret			;84a1
choca:		; Que casilla ha tocado: cada clase tiene su premio y su fuerza
	ld ix,0cc67h		;84a2   ; la casilla de este contacto
	ld a,(0cc8ah)		;84a6   ; que contacto es
	ld e,a			;84a9
	ld d,000h		;84aa
	add ix,de		;84ac
	ld e,(ix+00ah)		;84ae   ; DE, donde esta en el mapa
	ld d,(ix+014h)		;84b1
	ld a,(ix+000h)		;84b4   ; el numero de casilla
	cp 040h		;84b7   ; de 40 a 47: un boton redondo
	jr c,choca_goma_quiza		;84b9
	cp 048h		;84bb
	jr nc,choca_goma_quiza		;84bd
	sub 040h		;84bf   ; de sus ocho trozos, cual
	ld c,a			;84c1
	ld b,000h		;84c2
	ld hl,08b5ah		;84c4   ; lo que dista del primero
	add hl,bc			;84c7   ; las direcciones van por el byte bajo
	ld a,e			;84c8
	sub (hl)			;84c9
	ld e,a			;84ca   ; y si resta, por el alto
	sbc a,a			;84cb
	add a,d			;84cc
	ld d,a			;84cd
	ld hl,08b62h		;84ce   ; los siete botones
choca_que_boton:
	ld a,e			;84d1
	cp (hl)			;84d2   ; esta?
	inc hl			;84d3
	jr nz,choca_otro_boton		;84d4
	ld a,d			;84d6   ; y el alto
	cp (hl)			;84d7
	jr z,choca_boton		;84d8
choca_otro_boton:
	inc hl			;84da
	inc b			;84db
	jr choca_que_boton		;84dc
choca_boton:
	ld c,b			;84de
	ld b,003h		;84df   ; tres cuadros encendido
	ld d,006h		;84e1   ; con 6 de velocidad ya salta
	ld e,02ah		;84e3   ; 42 de fuerza
	ld hl,00100h		;84e5   ; 1.000 puntos
	jp choca_fuerte		;84e8   ; y rebota con fuerza
choca_goma_quiza:
	cp 071h		;84eb   ; 71, 74, 76 y 17: las gomas
	jr z,L_84FB		;84ed
	cp 076h		;84ef
	jr z,L_84FB		;84f1
	cp 074h		;84f3
	jr z,L_84FB		;84f5
	cp 017h		;84f7
	jr nz,choca_diana_quiza		;84f9
L_84FB:
	ld hl,08b70h		;84fb   ; los 18 trozos de goma
choca_que_goma:
	ld a,e			;84fe
	cp (hl)			;84ff   ; esta?
	inc hl			;8500
	jr nz,choca_otra_goma		;8501
	ld a,d			;8503   ; y el alto
	cp (hl)			;8504
	jr z,choca_goma		;8505
choca_otra_goma:
	inc hl			;8507
	inc hl			;8508
	jr choca_que_goma		;8509
choca_goma:
	inc hl			;850b
	ld a,(hl)			;850c   ; cual de las ocho, para pintarla
	ld (0e287h),a		;850d   ; el reloj 12 la pintara
	ld b,003h		;8510   ; tres cuadros
	ld c,00ch		;8512   ; su reloj, el 12
	ld d,00ch		;8514   ; hay que darle con 12
	ld e,025h		;8516   ; 37 de fuerza
	ld hl,00001h		;8518   ; 10 puntos
	jr choca_fuerte		;851b
choca_diana_quiza:
	cp 057h		;851d   ; 57 y 58: las dianas que se caen
	jr z,choca_diana		;851f
	cp 058h		;8521
	jr nz,choca_puerta_quiza		;8523
choca_diana:
	ld hl,08ba6h		;8525   ; las quince
choca_que_diana:
	ld a,e			;8528   ; el byte bajo
	cp (hl)			;8529
	inc hl			;852a
	jr nz,choca_otra_diana		;852b
	ld a,d			;852d   ; y el alto
	cp (hl)			;852e
	jr z,choca_cae		;852f
choca_otra_diana:
	inc hl			;8531
	inc hl			;8532
	jr choca_que_diana		;8533
choca_cae:
	inc hl			;8535
	xor a			;8536   ; deja de chocar
	ld (de),a			;8537   ; su casilla del mapa, a 0
	ld c,(hl)			;8538   ; su grupo, de 0 a 4
	call diana		;8539
	jr choca_normal		;853c   ; y rebota como en una pared
choca_puerta_quiza:
	cp 026h		;853e   ; 26: la puerta de arriba a la derecha
	jr nz,choca_frutas_quiza		;8540
	exx			;8542
	call velocidad_lee		;8543   ; hacia donde va la bola
	ld a,l			;8546
	exx			;8547
	and a			;8548   ; desde dentro: es una pared
	jp p,choca_normal		;8549
	xor a			;854c   ; hacia la izquierda: se abre
	ld (de),a			;854d
	jp puerta_abre		;854e   ; y no rebota
choca_frutas_quiza:
	cp 028h		;8551   ; 28 a 2D: las tres parejas que mueven las frutas
	jr c,choca_diana_1000_quiza		;8553
	cp 02eh		;8555
	jr nc,choca_diana_1000_quiza		;8557
	sub 028h		;8559   ; que ventana
	rra			;855b
	call gira_fruta		;855c
	jr choca_normal		;855f
choca_diana_1000_quiza:
	cp 02eh		;8561   ; 2E: la que paga cada vez mas
	jr nz,choca_diana_300_quiza		;8563
	call velocidad_lee		;8565   ; la velocidad
	ld a,l			;8568   ; solo si se le da hacia la izquierda
	and a			;8569
	jp p,choca_normal		;856a   ; por detras, nada
	call diana_1000		;856d   ; paga y sube
	ld hl,00000h		;8570   ; los puntos ya estan dados
	ld b,l			;8573
	ld c,016h		;8574   ; reloj 22: cae en E302, que no usa nadie
	ld d,001h		;8576   ; al menor roce
	ld e,01fh		;8578   ; 31 de fuerza
	jr choca_fuerte		;857a
choca_diana_300_quiza:
	cp 027h		;857c   ; 27: la verde de la pantalla de arriba
	jr nz,choca_normal		;857e
	call diana_300		;8580   ; el borde en verde, puntos y bono
	jr choca_normal		;8583
choca_fuerte:		; B, cuadros encendido; C, su reloj; D, con cuanta velocidad salta; E, la fuerza; HL, los puntos
	exx			;8585
	call azar		;8586   ; un poco de azar
	and 01fh		;8589
	sub 00fh		;858b   ; entre -15 y 16
	ld hl,0cc97h		;858d   ; el angulo contra la pared
	add a,(hl)			;8590   ; torcido, para que no salga siempre igual
	jr z,choca_calcula		;8591   ; de 1 a 126: si no, como venia
	cp 07fh		;8593
	jr nc,choca_calcula		;8595
	ld (hl),a			;8597
choca_calcula:
	call descompone		;8598
	exx			;859b
	ld a,(0cc99h)		;859c   ; venia con bastante fuerza?
	cp d			;859f
	jr c,choca_flojo		;85a0   ; no: un rebote cualquiera
	rra			;85a2   ; la mitad
	add a,e			;85a3   ; mas la fuerza del boton
	ld (0cc99h),a		;85a4   ; y queda reforzada
	push hl			;85a7
	ld a,b			;85a8
	ld b,000h		;85a9   ; su reloj
	ld hl,0e2ech		;85ab   ; los relojes
	add hl,bc			;85ae
	ld (hl),a			;85af   ; encendido
	pop de			;85b0
	call suma_puntos		;85b1   ; y los puntos
	jr choca_compone		;85b4
choca_normal:
	call descompone		;85b6   ; cada parte de la velocidad
choca_flojo:
	ld hl,0cc99h		;85b9   ; la parte contra la pared
	srl (hl)		;85bc   ; contra la pared se pierde la mitad
choca_compone:
	ld a,(0cc99h)		;85be   ; la parte contra la pared
	ld l,a			;85c1
compone:		; Vuelve a juntar las dos partes. L, la que sale de la pared; devuelve la velocidad en L y E
	ld a,07fh		;85c2   ; 127 como mucho
	cp l			;85c4
	jr nc,compone_tope		;85c5
	ld l,a			;85c7
compone_tope:
	exx			;85c8
	ld hl,(0cc9ah)		;85c9   ; el cuadrado de la parte a lo largo
	ld h,0c8h		;85cc
	ld a,001h		;85ce   ; 127 al cuadrado es 3F01
	sub (hl)			;85d0   ; 127 al cuadrado menos el suyo
	ld c,a			;85d1
	inc h			;85d2
	ld a,03fh		;85d3   ; 3F, el byte alto de 127 al cuadrado
	sbc a,(hl)			;85d5
	ld h,a			;85d6
	ld l,c			;85d7
	call raiz		;85d8   ; lo que cabe hasta 127 en total
	exx			;85db
	cp l			;85dc   ; mas de lo que cabe?
	jr c,compone_suma		;85dd
	ld a,l			;85df
compone_suma:
	ld (0cc99h),a		;85e0   ; la parte contra la pared
	ld a,(0cc9bh)		;85e3   ; hacia fuera de la pared
	call coseno		;85e6   ; su coseno: de lado
	ld a,(0cc99h)		;85e9   ; la parte contra la pared
	call por_de		;85ec
	push hl			;85ef   ; lo mismo con la otra
	ld a,(0cc9ch)		;85f0   ; a lo largo de la pared
	call coseno		;85f3
	ld a,(0cc9ah)		;85f6   ; la parte a lo largo
	call por_de		;85f9
	pop hl			;85fc   ; las dos, de lado
	add a,h			;85fd   ; sumadas: de lado
	push af			;85fe
	ld a,(0cc9bh)		;85ff   ; ahora los senos: de alto
	call seno		;8602
	ld a,(0cc99h)		;8605   ; la parte contra la pared
	call por_de		;8608
	push hl			;860b
	ld a,(0cc9ch)		;860c   ; a lo largo de la pared
	call seno		;860f
	ld a,(0cc9ah)		;8612   ; la parte a lo largo
	call por_de		;8615
	pop hl			;8618   ; las dos, de alto
	add a,h			;8619   ; sumadas: de alto
	ld e,a			;861a
	pop af			;861b   ; de lado
	ld l,a			;861c
	and a			;861d
	ret			;861e

; ----------------------------------------------------------------------
; ===== LA PENDIENTE =====
; ----------------------------------------------------------------------
cuenta_borde:		; Desde el punto tocado, cuantos puntos seguidos de borde hay hacia el lado CC93. E, cuantos (15 como mucho); D, 1 si acaba en pared y 0 si acaba en hueco
	ld hl,(0e25bh)		;861f   ; el punto de mas alla: tendria que ser hueco
	ld a,(0e25dh)		;8622   ; el punto de mas alla, alto
	ld e,a			;8625
	call donde		;8626   ; su casilla
	push hl			;8629   ; a salvo mientras se busca la otra
	ld a,(0cc90h)		;862a   ; y su bit
	ld (0cc9dh),a		;862d   ; el punto de lado, guardado
	ex af,af'			;8630
	ld a,(0cc91h)		;8631   ; el punto de la casilla, de alto
	ld (0cc9eh),a		;8634   ; el punto de alto, en la casilla de fuera
	ld hl,(0e25fh)		;8637   ; el punto tocado: pared
	ld a,(0e261h)		;863a   ; el punto tocado, alto
	ld e,a			;863d
	call donde		;863e
	pop de			;8641   ; DE, la casilla de fuera; HL, la de la pared
	ld bc,0000eh		;8642   ; B cuenta; C, el tope
	ld a,(0cc93h)		;8645   ; 0, hacia la derecha; 1, izquierda; 2, arriba; 3, abajo
	cp 002h		;8648   ; en vertical?
	jr nc,borde_alto		;864a
	and a			;864c
	jr nz,borde_a_izq		;864d   ; a la izquierda?
	call dibujo_dos		;864f   ; los dos dibujos
	ex af,af'			;8652   ; cuantos puntos hay que saltar
	and a			;8653
	jr z,borde_a_der_ocho		;8654
	ld b,a			;8656   ; tantos puntos
	ex af,af'			;8657
	ld a,(de)			;8658   ; A, fuera; C, la pared
	ld c,(hl)			;8659
borde_a_der_corre:
	add a,a			;865a
	sla c		;865b
	djnz borde_a_der_corre		;865d
	ex af,af'			;865f   ; lo que queda de la casilla
	sub 008h		;8660   ; lo que queda hasta ocho
	neg		;8662
	ld b,a			;8664
	ex af,af'			;8665
	jr borde_a_der_punto		;8666
borde_a_der_casilla:
	call dibujo_dos		;8668   ; sus dibujos
borde_a_der_ocho:
	ld b,008h		;866b
	ld a,(de)			;866d   ; empieza en el borde
	ld c,(hl)			;866e
borde_a_der_punto:
	sla c		;866f   ; sigue habiendo pared?
	jr nc,borde_acaba		;8671   ; se acaba en hueco
	add a,a			;8673   ; y fuera sigue el hueco?
	jr c,borde_acaba		;8674   ; no: se acaba en pared
	exx			;8676   ; uno mas
	inc b			;8677
	dec c			;8678
	jr z,borde_tope		;8679   ; el tope
	exx			;867b   ; hasta ocho
	djnz borde_a_der_punto		;867c
	exx			;867e
	inc de			;867f   ; la casilla siguiente
	inc hl			;8680
	jr borde_a_der_casilla		;8681
borde_a_izq:		; Lo mismo, hacia la izquierda
	call dibujo_dos		;8683   ; los dibujos
	ex af,af'			;8686
	ld c,a			;8687
	sub 007h		;8688   ; ya en el borde de la casilla
	jr z,borde_a_izq_ocho		;868a
	neg		;868c
	ld b,a			;868e   ; los que hay que saltar
	ld a,c			;868f
	ex af,af'			;8690   ; a salvo
	ld a,(de)			;8691
	ld c,(hl)			;8692
borde_a_izq_corre:
	rra			;8693
	sra c		;8694   ; el dibujo se llena por la izquierda
	djnz borde_a_izq_corre		;8696
	ex af,af'			;8698
	ld b,a			;8699   ; los que quedan, mas este
	inc b			;869a
	ex af,af'			;869b
	jr borde_a_izq_punto		;869c
borde_a_izq_casilla:
	call dibujo_dos		;869e   ; sus dibujos
borde_a_izq_ocho:
	ld b,008h		;86a1
	ld a,(de)			;86a3
	ld c,(hl)			;86a4
borde_a_izq_punto:
	srl c		;86a5   ; pared?
	jr nc,borde_acaba		;86a7
	rra			;86a9   ; y hueco fuera?
	jr c,borde_acaba		;86aa
	exx			;86ac   ; uno mas
	inc b			;86ad   ; uno mas
	dec c			;86ae
	jr z,borde_tope		;86af
	exx			;86b1
	djnz borde_a_izq_punto		;86b2   ; hasta ocho
	exx			;86b4
	dec de			;86b5   ; la casilla de antes
	dec hl			;86b6
	jr borde_a_izq_casilla		;86b7
borde_acaba:
	exx			;86b9
	ld e,b			;86ba
	ld d,000h		;86bb
	rl d		;86bd   ; D, por que ha acabado
	ret			;86bf
borde_vert_acaba:
	exx			;86c0
borde_tope:
	ld e,b			;86c1
	ld d,000h		;86c2
	ret z			;86c4   ; por el tope: 0
	inc d			;86c5
	ret			;86c6
borde_alto:		; Hacia arriba o hacia abajo: el mismo bit, de fila en fila
	exx			;86c7
	ex af,af'			;86c8
	ld l,a			;86c9   ; el bit de lo de fuera
	ld h,000h		;86ca
	ld bc,08aech		;86cc   ; un byte por bit
	add hl,bc			;86cf
	ld a,(hl)			;86d0
	ex af,af'			;86d1
	ld a,(0cc90h)		;86d2   ; el bit de la pared
	ld l,a			;86d5
	ld h,000h		;86d6
	add hl,bc			;86d8   ; en la tabla de bits
	ld a,(hl)			;86d9
	ld (0cc9fh),a		;86da   ; el bit de la pared
	call dibujo_dos_exx		;86dd   ; los dos dibujos
	ld a,(0cc93h)		;86e0   ; arriba o abajo
	cp 002h		;86e3
	jr nz,borde_baja		;86e5
	ld b,c			;86e7   ; contando el suyo
	inc b			;86e8
	ld a,007h		;86e9   ; al subir se entra por la fila de abajo
	ld (0cc9eh),a		;86eb   ; el punto de alto, en la casilla de fuera
	ld (0cc91h),a		;86ee   ; el punto de la casilla, de alto
	jr borde_sube		;86f1
borde_sube_casilla:
	call dibujo_dos		;86f3   ; sus dibujos
	ld b,008h		;86f6   ; ahora, los ocho
borde_sube:
	ex af,af'			;86f8
	ld c,a			;86f9
	ex af,af'			;86fa
borde_sube_punto:
	ld a,(0cc9fh)		;86fb   ; el bit de la pared
	and (hl)			;86fe   ; pared?
	jr z,borde_vert_acaba		;86ff
	ld a,(de)			;8701   ; y fuera, hueco?
	and c			;8702
	jr nz,borde_vert_acaba		;8703   ; se acaba en pared
	dec de			;8705   ; la fila de encima, en los dos dibujos
	dec hl			;8706
	exx			;8707   ; uno mas
	inc b			;8708
	dec c			;8709   ; 14 como mucho
	jr z,borde_tope		;870a
	exx			;870c
	djnz borde_sube_punto		;870d   ; hasta el borde de arriba
	exx			;870f
	ld a,l			;8710   ; la casilla de encima: 32 menos
	sub 020h		;8711
	ld l,a			;8713
	ld a,h			;8714
	sbc a,a			;8715   ; fallo del juego: `sbc a,a` en vez de `sbc a,0`. El byte alto queda a 0 o a FF, y la casilla se lee de la BIOS o del final de la RAM
	ld h,a			;8716
	ld a,e			;8717   ; lo mismo con la otra
	sub 020h		;8718
	ld e,a			;871a
	ld a,d			;871b   ; el mismo `sbc a,a`
	sbc a,a			;871c
	ld d,a			;871d
	jr borde_sube_casilla		;871e
borde_baja:
	ld a,008h		;8720
	sub c			;8722
	ld b,a			;8723
	xor a			;8724   ; al bajar se entra por la de arriba
	ld (0cc9eh),a		;8725   ; el punto de alto, en la casilla de fuera
	ld (0cc91h),a		;8728   ; el punto de la casilla, de alto
	jr borde_baja_fila		;872b
borde_baja_casilla:
	call dibujo_dos		;872d   ; otra casilla
	ld b,008h		;8730
borde_baja_fila:
	ex af,af'			;8732
	ld c,a			;8733
	ex af,af'			;8734
borde_baja_punto:
	ld a,(0cc9fh)		;8735   ; el bit de la pared
	and (hl)			;8738   ; pared?
	jr z,borde_vert_acaba		;8739
	ld a,(de)			;873b   ; y fuera, hueco?
	and c			;873c
	jp nz,borde_vert_acaba		;873d
	inc de			;8740
	inc hl			;8741   ; uno mas
	exx			;8742   ; a las otras cuentas
	inc b			;8743
	dec c			;8744   ; 14 como mucho
	jp z,borde_tope		;8745
	exx			;8748
	djnz borde_baja_punto		;8749   ; hasta el borde de abajo
	exx			;874b   ; la casilla de debajo: 32 mas
	ld a,l			;874c
	add a,020h		;874d
	ld l,a			;874f
	ld a,h			;8750   ; el byte alto, mal
	adc a,a			;8751   ; el mismo fallo, con `adc a,a`: el byte alto se dobla, y la casilla se lee de la ROM
	ld h,a			;8752
	ld a,e			;8753
	add a,020h		;8754
	ld e,a			;8756   ; lo mismo con la otra
	ld a,d			;8757   ; el mismo `adc a,a`
	adc a,a			;8758
	ld d,a			;8759
	jr borde_baja_casilla		;875a
dibujo_dos_exx:
	exx			;875c
dibujo_dos:		; DE y HL, dos casillas del mapa: las cambia por la fila de sus dibujos
	ld a,(de)			;875d   ; la casilla de fuera
	exx			;875e
	ld l,a			;875f   ; el dibujo de la casilla de fuera
	ld h,000h		;8760
	ld b,h			;8762
	add hl,hl			;8763   ; ocho bytes por dibujo
	add hl,hl			;8764
	add hl,hl			;8765
	ld de,0ce57h		;8766   ; los dibujos de las casillas
	add hl,de			;8769
	ld a,(0cc9eh)		;876a   ; la fila
	ld c,a			;876d
	add hl,bc			;876e
	push hl			;876f
	exx			;8770   ; la de la pared
	ld a,(hl)			;8771   ; la casilla de la pared
	exx			;8772
	ld l,a			;8773
	ld h,b			;8774
	add hl,hl			;8775
	add hl,hl			;8776   ; ocho bytes por dibujo
	add hl,hl			;8777
	add hl,de			;8778
	ld a,(0cc91h)		;8779   ; su fila
	ld c,a			;877c
	add hl,bc			;877d   ; la fila de la pared en HL
	pop de			;877e   ; y la de fuera en DE
	ret			;877f
dibujo_fila:		; HL, el byte del dibujo de la casilla A en la fila CC91
	ld h,000h		;8780
	ld d,h			;8782
	ld l,a			;8783
	add hl,hl			;8784   ; ocho bytes por dibujo
	add hl,hl			;8785
	add hl,hl			;8786
	ld bc,0ce57h		;8787   ; los dibujos de las casillas
	add hl,bc			;878a
	ld a,(0cc91h)		;878b   ; el punto de la casilla, de alto
	ld e,a			;878e
	add hl,de			;878f
	ret			;8790
dibujo_copia:		; El dibujo de la casilla A, a la ventana. Acarreo en AF' si no es la 0
	cp 000h		;8791   ; la 0 es el hueco
	jr z,dibujo_copia_ya		;8793
	ex af,af'			;8795
	scf			;8796   ; hay algo
	ex af,af'			;8797
dibujo_copia_ya:
	ld h,000h		;8798
	ld l,a			;879a
	add hl,hl			;879b   ; ocho bytes por dibujo
	add hl,hl			;879c
	add hl,hl			;879d
	ld bc,0ce57h		;879e   ; los dibujos de las casillas
	add hl,bc			;87a1
	ld bc,00008h		;87a2   ; ocho filas
	ldir		;87a5
	ret			;87a7
donde:		; L, columna, y E, alto: en HL, su casilla en el mapa de choques; en CC90 y CC91, el punto de dentro
	ld a,l			;87a8   ; el punto de la casilla
	and 007h		;87a9
	ld (0cc90h),a		;87ab   ; el punto de la casilla, de lado
	ld a,l			;87ae
	rra			;87af   ; la casilla
	rra			;87b0
	rra			;87b1
	and 01fh		;87b2   ; la columna, en casillas
	ld d,a			;87b4
	ld a,e			;87b5
	and 007h		;87b6
	ld (0cc91h),a		;87b8   ; el punto de la casilla, de alto
	ld a,e			;87bb
	and 0f8h		;87bc   ; la fila, en ocho puntos
	cp 0f8h		;87be   ; por encima de la pantalla: la fila de antes
	ld h,000h		;87c0
	jr c,donde_fila		;87c2
	dec h			;87c4   ; negativa
donde_fila:
	ld l,a			;87c5
	add hl,hl			;87c6   ; 32 casillas por fila
	add hl,hl			;87c7
	ld a,d			;87c8   ; mas la columna
	add a,l			;87c9
	ld l,a			;87ca
	ld de,(0cca7h)		;87cb   ; la pantalla en que esta la bola
	add hl,de			;87cf   ; su direccion
	ret			;87d0

; ----------------------------------------------------------------------
; DATOS sobra_2: Codigo que nadie usa: haria lo de `donde` con la fila en E y
;   la columna en L, sin puntos (ld a,e / tres veces add a,a / ld d,l / jr
;   87BE)
;   0x87d1..0x87d8  (7 bytes)
DATA_sobra_2:
	defb 07bh,087h,087h,087h,055h,018h,0e6h	; 87d1

; ======================================================================
; CODIGO 0x87d8..0x8a8a  (690 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS FLIPPERS Y LA BOLA =====
; Los flippers no estan en el mapa de choques: se calculan aparte. Cada uno, 14 bytes en CD3E: +0 columna del eje, +1 alto, +2 lado (0, izquierdo), +3 otra vez la columna, +4 y +5 el alto de la cara de arriba y de la de abajo, +6 a +11 su postura (lo que mide, el alto de la punta y el angulo, para cada cara) y +12 y +13 si se mueve.
; ----------------------------------------------------------------------
flippers:		; Mira si la bola toca un flipper, y la golpea
	ld ix,0cd3eh		;87d8   ; los de esta pantalla
	call bola_lee		;87dc   ; donde esta
flipper_punta:
	ld a,(ix+000h)		;87df   ; no hay mas?
	and a			;87e2
	jp z,flipper_palas		;87e3   ; a mirar las palas
	ld a,e			;87e6
	sub (ix+004h)		;87e7   ; el alto de la bola, contado desde la punta
	sub (ix+008h)		;87ea
	exx			;87ed
	ld e,a			;87ee   ; el alto que las separa
	exx			;87ef
	jp p,L_87F5		;87f0
	neg		;87f3
L_87F5:
	cp 004h		;87f5   ; a menos de 4 puntos?
	jr nc,flipper_punta_otro		;87f7
	ld b,a			;87f9
	ld a,l			;87fa   ; y la columna
	sub (ix+003h)		;87fb
	sub (ix+006h)		;87fe   ; menos lo que mide la pala
	ld c,a			;8801
	exx			;8802
	ld l,a			;8803   ; y la columna que las separa
	exx			;8804
	jp p,L_880A		;8805
	neg		;8808
L_880A:
	cp 007h		;880a   ; y a menos de 7?
	jr c,flipper_punta_cerca		;880c
flipper_punta_otro:
	ld bc,0000eh		;880e   ; 14 bytes por flipper
	add ix,bc		;8811
	jr flipper_punta		;8813
flipper_punta_cerca:
	ld e,b			;8815   ; los dos sin signo
	ld l,a			;8816
	ld a,c			;8817
	and a			;8818
	jr z,flipper_punta_mide		;8819   ; justo encima
	xor (ix+002h)		;881b   ; del lado del eje: no es la punta
	jp m,flipper_palas		;881e
flipper_punta_mide:
	ld h,0c8h		;8821   ; la distancia al cuadrado
	ld d,h			;8823
	ld a,(de)			;8824   ; el cuadrado de uno
	add a,(hl)			;8825   ; mas el del otro
	cp 02ah		;8826   ; menos de 42: tocada
	jr nc,flipper_palas		;8828
	ld a,(0cca0h)		;882a   ; ya le habia dado en el paso anterior?
	and a			;882d
	jr nz,flipper_palas_ya		;882e   ; entonces nada
	exx			;8830
	call angulo		;8831   ; el angulo desde la punta
	ld c,a			;8834
	sub (ix+00ah)		;8835   ; contado desde la pala
	ld l,a			;8838   ; la tabla de senos
	ld h,0cbh		;8839
	ld a,(hl)			;883b   ; el seno
	rra			;883c
	rra			;883d   ; entre cuatro
	and 03fh		;883e
	ld (0cca1h),a		;8840   ; cuanto empuja la punta
	ld a,c			;8843
	sub 040h		;8844   ; la pared, perpendicular
	ld c,a			;8846
	add a,014h		;8847   ; cerca de la horizontal, siempre 20 a un lado o a otro
	cp 028h		;8849   ; a menos de 20 de la horizontal?
	ld a,c			;884b
	jr nc,flipper_punta_pared		;884c
	ld a,(ix+002h)		;884e
	and a			;8851   ; izquierdo o derecho?
	ld a,014h		;8852
	jr nz,flipper_punta_pared		;8854   ; 20, para el derecho
	ld a,0ech		;8856   ; y -20, para el izquierdo
flipper_punta_pared:
	ld (0cc94h),a		;8858   ; la direccion de la pared
	ld hl,08bd3h		;885b   ; hacia que lado apartarla
flipper_punta_lado:
	cp (hl)			;885e   ; de mayor a menor
	inc hl			;885f
	jr c,flipper_punta_lado		;8860   ; hasta el primero que sea menor o igual
	ld de,00004h		;8862
	add hl,de			;8865
	ld a,(hl)			;8866   ; cinco bytes mas alla
	ld (0cc92h),a		;8867   ; el lado de la pared
	ld a,(ix+00ch)		;886a   ; se mueve?
	ld (0cca0h),a		;886d   ; el flipper que golpeo se movia?
	and a			;8870   ; 2, quieto; 3, en marcha
	ld a,002h		;8871
	jr z,flipper_punta_tipo		;8873
	inc a			;8875
flipper_punta_tipo:
	ld (0cc95h),a		;8876   ; 0, pared; 1, pala; 2, punta; 3, punta en marcha
	jp flipper_golpe		;8879
flipper_palas:
	xor a			;887c   ; no es la punta
	ld (0cca0h),a		;887d   ; el flipper que golpeo se movia?
flipper_palas_ya:
	ld ix,0cd3eh		;8880   ; otra vez desde el primero
	call bola_lee		;8884   ; donde esta
flipper_pala:
	ld c,(ix+000h)		;8887   ; el eje
	inc c			;888a
	dec c			;888b
	ret z			;888c   ; no hay mas: nada
	ld a,(ix+002h)		;888d   ; el izquierdo va a la derecha del eje
	and a			;8890
	ld a,l			;8891
	jr nz,flipper_pala_der		;8892
	sub c			;8894   ; a que distancia del eje
	jp m,flipper_pala_otro		;8895
	cp (ix+006h)		;8898   ; dentro de lo que mide?
	jr c,flipper_pala_alto		;889b   ; si: ahora, el alto
	jr flipper_pala_otro		;889d   ; mas alla: el siguiente flipper
flipper_pala_der:
	sub c			;889f   ; el derecho, hacia la izquierda
	jp p,flipper_pala_otro		;88a0
	cp (ix+006h)		;88a3
	jr c,flipper_pala_otro		;88a6
flipper_pala_alto:
	ld a,e			;88a8
	sub (ix+001h)		;88a9   ; el alto
	jp m,flipper_pala_otro		;88ac
	cp 022h		;88af   ; y entre 0 y 34 puntos por debajo del eje?
	jr c,flipper_pala_mide		;88b1
flipper_pala_otro:
	ld bc,0000eh		;88b3   ; 14 bytes mas alla
	add ix,bc		;88b6
	jr flipper_pala		;88b8   ; el segundo
flipper_pala_mide:
	ld a,l			;88ba   ; la bola, contada desde el eje
	sub (ix+003h)		;88bb
	ld l,a			;88be   ; a la derecha es positivo
	exx			;88bf
	ld e,a			;88c0   ; y para las otras cuentas, tambien
	exx			;88c1
	xor a			;88c2
	ld h,a			;88c3
	push hl			;88c4   ; la distancia al eje se usa luego
	ld (0cc92h),a		;88c5   ; la cara de arriba
	ld a,e			;88c8
	sub (ix+004h)		;88c9
	ld e,a			;88cc   ; el alto, desde el eje
	ld a,(ix+002h)		;88cd
	ld (0cca2h),a		;88d0   ; izquierdo o derecho
	push de			;88d3
	call angulo		;88d4   ; el angulo de la bola
	pop de			;88d7
	ld c,(ix+00ah)		;88d8
	sub c			;88db   ; contra el de la pala
	ld a,c			;88dc
	jp p,flipper_pala_cara		;88dd   ; por encima
	inc ix		;88e0   ; por debajo: IX uno mas alla, y salen los datos de la otra cara
	ld hl,0cc92h		;88e2   ; el lado de la pared
	inc (hl)			;88e5   ; y la bola se apartara hacia abajo
	call bola_lee		;88e6   ; donde esta
	ld a,e			;88e9   ; el alto, desde la cara de abajo
	sub (ix+004h)		;88ea
	ld e,a			;88ed
	ld a,(ix+00ah)		;88ee   ; el angulo de esa cara
flipper_pala_cara:
	ld (0cc94h),a		;88f1   ; la cara es la pared
	ld a,(ix+006h)		;88f4   ; el producto cruzado: lo que se separa de la pala
	call por_con_signo		;88f7   ; multiplicados
	push hl			;88fa
	exx			;88fb
	ld a,(ix+008h)		;88fc
	call por_con_signo		;88ff   ; multiplicados
	pop de			;8902
	xor a			;8903
	sbc hl,de		;8904   ; la diferencia
	jp p,flipper_pala_dista		;8906   ; positiva
	sub l			;8909   ; sin signo
	ld l,a			;890a
	sbc a,a			;890b
	sub h			;890c
	ld h,a			;890d
flipper_pala_dista:
	ld a,060h		;890e   ; 96 como mucho
	sub l			;8910
	ld a,000h		;8911   ; lo que sobra hasta 96
	sbc a,h			;8913
	pop de			;8914
	ret c			;8915   ; no la toca
	ld a,e			;8916   ; a que distancia del eje
	and a			;8917
	jp p,flipper_pala_fuerza		;8918
	neg		;891b   ; sin signo
	ld e,a			;891d
flipper_pala_fuerza:
	ld hl,08bddh		;891e   ; cuanto mas lejos, mas fuerte: de 25 a 77
	add hl,de			;8921
	ld a,(hl)			;8922
	ld (0cca1h),a		;8923   ; el empujon del flipper
	ld a,001h		;8926   ; 1: es una pala
	ld (0cc95h),a		;8928   ; 0, pared; 1, pala; 2, punta; 3, punta en marcha
flipper_golpe:
	ld a,(ix+00ch)		;892b   ; se mueve?
	and a			;892e
	jr nz,flipper_empuja		;892f
	call incidencia		;8931   ; quieto: como una pared
	ret c			;8934
	call descompone		;8935
	call frena		;8938   ; si va deprisa, se frena a lo largo
	srl l		;893b   ; y contra la pala, la mitad
	call compone		;893d   ; otra vez juntas
	jp limita		;8940   ; y con el tope de 63
flipper_empuja:
	push af			;8943
	ld a,(0cc95h)		;8944   ; con la punta, el angulo ya esta
	cp 002h		;8947
	jr nc,flipper_rebota		;8949
	ld a,(0cca2h)		;894b   ; de que lado es
	and a			;894e
	ld bc,0cc94h		;894f   ; la direccion de la pared
	ld a,(bc)			;8952
	ld hl,08bf6h		;8953   ; cerca del eje, el tiro sale mas torcido
	add hl,de			;8956
	jr nz,$+4		;8957   ; a 895B, dentro del cp: `sub (hl)`, para el derecho
	add a,(hl)			;8959
	cp 096h		;895a   ; solo cuenta su segundo byte
	ld (bc),a			;895c
flipper_rebota:
	call velocidad_lee		;895d   ; la velocidad de la bola
	ld h,e			;8960
	push hl			;8961
	call angulo		;8962   ; hacia donde va
	ld (0cc96h),a		;8965   ; hacia donde va la bola
	ld c,a			;8968
	ld a,(0cc94h)		;8969   ; la direccion de la pared
	sub c			;896c
	pop hl			;896d
	ld e,h			;896e
	ld (0cc97h),a		;896f   ; el angulo contra la pala
	call modulo		;8972   ; su velocidad
	ld (0cc98h),a		;8975   ; la velocidad
	call descompone_a		;8978   ; las dos partes
	call frena		;897b
	ld a,(0cc97h)		;897e   ; se alejaba?
	and a			;8981
	jp p,flipper_suma		;8982
	xor a			;8985   ; entonces, en contra
	sub l			;8986
	ld l,a			;8987
flipper_suma:
	pop af			;8988   ; sube o baja?
	ld a,(0cca1h)		;8989   ; el empujon
	ld c,a			;898c
	jp m,flipper_baja		;898d   ; baja
	add a,l			;8990   ; lo que traia mas el empujon
	jp po,flipper_sin_desborde		;8991
	ld a,07fh		;8994   ; 127 como mucho
	jr flipper_mitad		;8996   ; y sigue
flipper_sin_desborde:
	ret m			;8998
flipper_mitad:
	srl a		;8999   ; la mitad de la suma, y otra vez el empujon
	add a,c			;899b   ; el empujon, otra vez
	ld l,a			;899c
flipper_pon:
	call compone		;899d   ; las dos partes juntas
	jp velocidad_pon		;89a0   ; aqui no hay tope de 63
flipper_baja:
	ld a,l			;89a3
	and a			;89a4
	ret m			;89a5   ; se alejaba: nada
	ld l,000h		;89a6   ; bajando no empuja
	jr flipper_pon		;89a8
frena:		; Con la bola a 15 o mas, lo que va a lo largo se queda en la mitad
	ld a,(0cc98h)		;89aa   ; la velocidad
	cp 00fh		;89ad   ; la velocidad
	ret c			;89af
	ld a,(0cc9ah)		;89b0   ; la parte a lo largo
	srl a		;89b3   ; la mitad
	ld (0cc9ah),a		;89b5   ; la parte a lo largo
	ret			;89b8
postura:		; La postura A (0-20) del flipper C (0, izquierdo), a la lista de 0xCCA3. A', si se mueve: 0, 1 o FF
	ld e,a			;89b9
	ld d,000h		;89ba
	ld hl,08c11h		;89bc   ; seis bytes por postura
	add hl,de			;89bf   ; donde empieza
	ld e,(hl)			;89c0
	ld hl,0cd5bh		;89c1   ; las del izquierdo
	inc c			;89c4
	dec c			;89c5
	jr z,postura_copia		;89c6
	ld hl,0cdd9h		;89c8   ; las del derecho
postura_copia:
	add hl,de			;89cb
	ld (0cca9h),hl		;89cc   ; de donde se copia
	ex af,af'			;89cf
	exx			;89d0
	ld de,(0cca3h)		;89d1   ; la lista de la pantalla
	cp 0d9h		;89d5   ; a la segunda vuelta entra en 89D6, dentro del cp: `exx`
	ld hl,(0cca9h)		;89d7   ; de donde se copia
	ld bc,00006h		;89da   ; la postura
	ldir		;89dd
	ld (de),a			;89df   ; si se mueve
	neg		;89e0   ; y con el signo cambiado, para la cara de abajo
	inc de			;89e2
	ld (de),a			;89e3   ; los dos bytes, seguidos
	neg		;89e4
	ld hl,00007h		;89e6   ; al flipper siguiente
	add hl,de			;89e9
	ex de,hl			;89ea
	exx			;89eb
	djnz $-22		;89ec   ; a 89D6
	exx			;89ee
	ld (0cca3h),de		;89ef   ; por donde ha quedado
	exx			;89f3
	ret			;89f4
pon_flippers:		; La lista de los dos flippers de la pantalla C
	xor a			;89f5
	ld b,001h		;89f6
	ld hl,0cd3eh		;89f8   ; los dos flippers
	ld (0cca3h),hl		;89fb   ; un puntero de paso
	call pon_flipper		;89fe   ; el izquierdo
	ld a,001h		;8a01
	call pon_flipper		;8a03   ; el derecho
	xor a			;8a06
	ld (de),a			;8a07   ; y un cero al final
	ret			;8a08
pon_flipper:
	ld e,c			;8a09
	ld d,000h		;8a0a
	ld hl,08c11h		;8a0c   ; seis bytes por pantalla
	add hl,de			;8a0f
	ld e,(hl)			;8a10
	ld hl,08c26h		;8a11   ; los ejes de los izquierdos
	and a			;8a14
	jr z,pon_flipper_copia		;8a15
	ld hl,08c3eh		;8a17   ; los de los derechos
pon_flipper_copia:
	add hl,de			;8a1a
	ld (0cca9h),hl		;8a1b   ; de donde se copia
	ld a,b			;8a1e
	ld de,(0cca3h)		;8a1f   ; un puntero de paso
	push bc			;8a23
pon_flipper_otro:
	ld hl,(0cca9h)		;8a24   ; de donde se copia
	ld bc,00006h		;8a27
	ldir		;8a2a   ; cuatro bytes de sitio y ejes
	ld hl,00008h		;8a2c   ; deja sitio para la postura
	add hl,de			;8a2f
	ex de,hl			;8a30
	dec a			;8a31
	jr nz,pon_flipper_otro		;8a32   ; el siguiente
	ld (0cca3h),de		;8a34   ; para el otro flipper
	pop bc			;8a38
	ret			;8a39
prepara_posturas:		; Las 21 posturas: el derecho es el izquierdo con los lados cambiados
	ld b,015h		;8a3a   ; veintiuna
	ld de,0cd5bh		;8a3c   ; las posturas del izquierdo
	ld hl,0cdd9h		;8a3f   ; las del derecho
	ld ix,08c5fh		;8a42   ; la tabla se lee a la vez hacia delante...
	ld iy,08c92h		;8a46   ; ...y hacia atras: una postura alta es una baja del reves
posturas_otra:
	ld a,(ix+000h)		;8a4a   ; la cara de arriba
	call pon_y_contrario		;8a4d
	ld a,(iy+000h)		;8a50   ; y la de abajo
	call pon_y_contrario		;8a53
	ld a,(ix+001h)		;8a56   ; los altos, iguales para los dos
	ld (de),a			;8a59
	inc de			;8a5a
	ld (hl),a			;8a5b
	inc hl			;8a5c
	ld a,(iy+001h)		;8a5d   ; el alto por debajo del eje es negativo
	neg		;8a60
	ld (de),a			;8a62
	inc de			;8a63
	ld (hl),a			;8a64
	inc hl			;8a65
	ld a,(ix+002h)		;8a66   ; los angulos
	call pon_y_contrario		;8a69
	ld a,080h		;8a6c   ; 128 menos el angulo: mira hacia abajo
	sub (iy+002h)		;8a6e
	call pon_y_contrario		;8a71
	exx			;8a74
	ld de,00003h		;8a75   ; tres hacia delante
	add ix,de		;8a78
	ld de,0fffdh		;8a7a   ; y tres hacia atras
	add iy,de		;8a7d
	exx			;8a7f
	djnz posturas_otra		;8a80   ; veintiuna
	ret			;8a82
pon_y_contrario:		; A para el izquierdo y -A para el derecho
	ld (de),a			;8a83
	inc de			;8a84
	neg		;8a85   ; el contrario
	ld (hl),a			;8a87
	inc hl			;8a88
	ret			;8a89

; ----------------------------------------------------------------------
; DATOS filas_borde: Donde empieza cada fila en la lista siguiente
;   0x8a8a..0x8a93  (9 bytes)

; ----------------------------------------------------------------------
; ===== TABLAS DE LOS CHOQUES =====
; ----------------------------------------------------------------------
DATA_filas_borde:
	defb 000h,006h,00ah,00eh,012h,016h,01ah,01eh,022h	; 8a8a  ........"

; ----------------------------------------------------------------------
; DATOS puntos_borde: Los 20 puntos del borde de la bola: columna y numero,
;   fila a fila desde la de abajo
;   0x8a93..0x8abb  (40 bytes)
DATA_puntos_borde:
	defb 003h,006h,004h,005h	; 8a93
	defb 005h,004h,002h,007h	; 8a97
	defb 006h,003h,001h,008h	; 8a9b
	defb 007h,002h,000h,009h	; 8a9f
	defb 008h,001h,000h,00ah	; 8aa3
	defb 008h,000h,000h,00bh	; 8aa7
	defb 008h,013h,001h,00ch	; 8aab
	defb 007h,012h,002h,00dh	; 8aaf
	defb 006h,011h,003h,00eh	; 8ab3
	defb 004h,00fh,005h,010h	; 8ab7

; ----------------------------------------------------------------------
; DATOS lados_borde: Hacia donde se tantea desde cada punto: 0, arriba; 1,
;   abajo; 2, a la izquierda; 3, a la derecha
;   0x8abb..0x8acf  (20 bytes)
DATA_lados_borde:
	defb 002h,002h,002h,001h,001h,001h,001h,001h,003h,003h,003h,003h,003h,000h,000h,000h,000h,000h,002h,002h	; 8abb  ....................

; ----------------------------------------------------------------------
; DATOS coseno_borde: La columna de cada punto, de 4 a -4: 20 bytes, contando
;   con los de la tabla siguiente
;   0x8acf..0x8ad4  (5 bytes)
DATA_coseno_borde:
	defb 004h,004h,003h,002h,001h	; 8acf

; ----------------------------------------------------------------------
; DATOS seno_borde: Y su alto: la misma tabla, cinco puntos despues
;   0x8ad4..0x8ae8  (20 bytes)
DATA_seno_borde:
	defb 000h,0ffh,0feh,0fdh,0fch,0fch,0fch,0fdh,0feh,0ffh,000h,001h,002h,003h,004h,004h,004h,003h,002h,001h	; 8ad4  ....................

; ----------------------------------------------------------------------
; DATOS rectas: La direccion de una pared recta en cada lado
;   0x8ae8..0x8aec  (4 bytes)
DATA_rectas:
	defb 000h,080h,040h,0c0h	; 8ae8

; ----------------------------------------------------------------------
; DATOS bits: Los ocho bits de un byte
;   0x8aec..0x8af4  (8 bytes)
DATA_bits:
	defb 080h,040h,020h,010h,008h,004h,002h,001h	; 8aec  .@ .....

; ----------------------------------------------------------------------
; DATOS por_18: Donde empieza cada postura de la bola en CCAE
;   0x8af4..0x8afc  (8 bytes)
DATA_por_18:
	defb 000h,012h,024h,036h,048h,05ah,06ch,07eh	; 8af4  ..$6HZl~

; ----------------------------------------------------------------------
; DATOS borde: El borde de la bola: nueve filas de nueve puntos
;   0x8afc..0x8b0e  (18 bytes)
DATA_borde:
	defb 038h,000h	; 8afc
	defb 044h,000h	; 8afe
	defb 082h,000h	; 8b00
	defb 001h,001h	; 8b02
	defb 001h,001h	; 8b04
	defb 001h,001h	; 8b06
	defb 082h,000h	; 8b08
	defb 044h,000h	; 8b0a
	defb 038h,000h	; 8b0c

; ----------------------------------------------------------------------
; DATOS pendientes: El angulo de un escalon cada tantos puntos
;   0x8b0e..0x8b1e  (16 bytes)
DATA_pendientes:
	defb 020h,013h,00dh,00ah,008h,007h,006h,005h,005h,004h,004h,003h,003h,003h,003h,003h	; 8b0e   ...............

; ----------------------------------------------------------------------
; DATOS pared_minima: El menor angulo que puede tener la pared en cada punto
;   del borde
;   0x8b1e..0x8b32  (20 bytes)
DATA_pared_minima:
	defb 02dh,041h,053h,060h,061h,06dh,081h,093h,0a0h,0a1h,0adh,0c1h,0d3h,0e0h,0e1h,0edh,001h,013h,020h,021h	; 8b1e  -AS`am............ !

; ----------------------------------------------------------------------
; DATOS pared_margen: Y cuanto puede pasarse
;   0x8b32..0x8b46  (20 bytes)
DATA_pared_margen:
	defb 027h,01fh,018h,018h,01fh,027h,01fh,018h,018h,01fh,027h,01fh,018h,018h,01fh,027h,01fh,018h,018h,01fh	; 8b32  '....'....'....'....

; ----------------------------------------------------------------------
; DATOS pared_normal: Si no cabe, este
;   0x8b46..0x8b5a  (20 bytes)
DATA_pared_normal:
	defb 040h,04ah,058h,068h,076h,080h,08ah,098h,0a8h,0b6h,0c0h,0cah,0d8h,0e8h,0f6h,000h,00ah,018h,028h,036h	; 8b46  @JXhv.............(6

; ----------------------------------------------------------------------
; DATOS trozos_boton: Lo que dista cada casilla del boton (40-47) de la
;   primera
;   0x8b5a..0x8b62  (8 bytes)
DATA_trozos_boton:
	defb 000h,040h,020h,002h,042h,022h,001h,041h	; 8b5a  .@ .B".A

; ----------------------------------------------------------------------
; DATOS sitios_boton: Los siete botones redondos, en el mapa de choques
;   0x8b62..0x8b70  (14 bytes)
DATA_sitios_boton:
	defw 0d704h,0d75ch,0d97ch,0d985h,0dbe3h,0dea0h,0debbh	; 8b62

; ----------------------------------------------------------------------
; DATOS sitios_goma: Los 18 trozos de goma, y a cual de las ocho pertenecen
;   0x8b70..0x8ba6  (54 bytes)
DATA_sitios_goma:
	defb 01ch,0d8h,000h	; 8b70
	defb 03dh,0d8h,000h	; 8b73
	defb 027h,0d8h,001h	; 8b76
	defb 046h,0d8h,001h	; 8b79
	defb 0eah,0d9h,002h	; 8b7c
	defb 009h,0dah,002h	; 8b7f
	defb 0f9h,0d9h,003h	; 8b82
	defb 01ah,0dah,003h	; 8b85
	defb 09ch,0dah,004h	; 8b88
	defb 0bdh,0dah,004h	; 8b8b
	defb 0deh,0dbh,005h	; 8b8e
	defb 0ffh,0dbh,005h	; 8b91
	defb 020h,0dch,005h	; 8b94
	defb 0c8h,0dfh,006h	; 8b97
	defb 0e7h,0dfh,006h	; 8b9a
	defb 006h,0e0h,006h	; 8b9d
	defb 0dch,0dfh,007h	; 8ba0
	defb 0fdh,0dfh,007h	; 8ba3

; ----------------------------------------------------------------------
; DATOS sitios_diana: Las 15 dianas que se caen, y su grupo
;   0x8ba6..0x8bd3  (45 bytes)
DATA_sitios_diana:
	defb 0a8h,0d7h,000h	; 8ba6
	defb 0a9h,0d7h,000h	; 8ba9
	defb 0c9h,0dch,001h	; 8bac
	defb 0e9h,0dch,001h	; 8baf
	defb 009h,0ddh,001h	; 8bb2
	defb 084h,0dch,002h	; 8bb5
	defb 085h,0dch,002h	; 8bb8
	defb 086h,0dch,002h	; 8bbb
	defb 07fh,0dch,003h	; 8bbe
	defb 080h,0dch,003h	; 8bc1
	defb 081h,0dch,003h	; 8bc4
	defb 0e6h,0deh,004h	; 8bc7
	defb 006h,0dfh,004h	; 8bca
	defb 026h,0dfh,004h	; 8bcd
	defb 046h,0dfh,004h	; 8bd0

; ----------------------------------------------------------------------
; DATOS lados_punta: Para la punta del flipper: angulo menor de..., y cinco
;   bytes despues, hacia donde apartarse
;   0x8bd3..0x8bdd  (10 bytes)
DATA_lados_punta:
	defb 0e0h,0a0h,060h,020h,000h	; 8bd3
	defb 000h,003h,001h,002h,000h	; 8bd8

; ----------------------------------------------------------------------
; DATOS fuerza_pala: Lo que empuja el flipper, segun la distancia al eje
;   0x8bdd..0x8bf6  (25 bytes)
DATA_fuerza_pala:
	defb 019h,01eh,023h,028h,02dh,032h,037h,039h,03ch,03eh,041h,043h,046h,046h,048h,048h,048h,048h,04bh,04bh,04dh,04dh,04dh,04dh,04dh	; 8bdd  ..#(-279<>ACFFHHHHKKMMMMM

; ----------------------------------------------------------------------
; DATOS tuerce_pala: Lo que tuerce el tiro, segun la distancia al eje
;   0x8bf6..0x8c11  (27 bytes)
DATA_tuerce_pala:
	defb 010h,010h,00eh,00eh,00ch,00ch,00ah,00ah,008h,008h,007h,007h,006h,006h,005h,005h,004h,004h,003h,003h,002h,002h,001h,001h,000h,000h,000h	; 8bf6  ...........................

; ----------------------------------------------------------------------
; DATOS por_6: Los multiplos de seis
;   0x8c11..0x8c26  (21 bytes)
DATA_por_6:
	defb 000h,006h,00ch,012h,018h,01eh,024h,02ah,030h,036h,03ch,042h,048h,04eh,054h,05ah,060h,066h,06ch,072h,078h	; 8c11  ......$*06<BHNTZ`flrx

; ----------------------------------------------------------------------
; DATOS ejes_izq: El flipper izquierdo de cada pantalla: columna, alto, lado,
;   columna, y alto de las dos caras
;   0x8c26..0x8c3e  (24 bytes)
DATA_ejes_izq:
	defb 038h,083h,000h,038h,08fh,098h	; 8c26
	defb 038h,083h,000h,038h,08fh,098h	; 8c2c
	defb 028h,083h,000h,028h,08fh,098h	; 8c32
	defb 038h,093h,000h,038h,09fh,0a8h	; 8c38

; ----------------------------------------------------------------------
; DATOS ejes_der: El derecho
;   0x8c3e..0x8c56  (24 bytes)
DATA_ejes_der:
	defb 077h,083h,0ffh,077h,08fh,098h	; 8c3e
	defb 077h,083h,0ffh,077h,08fh,098h	; 8c44
	defb 067h,083h,0ffh,067h,08fh,098h	; 8c4a
	defb 077h,093h,0ffh,077h,09fh,0a8h	; 8c50

; ----------------------------------------------------------------------
; DATOS posturas: Una cara del flipper en 24 posturas: lo que mide, el alto de
;   la punta y el angulo. Se lee a la vez desde los dos lados
;   0x8c56..0x8c9e  (72 bytes)
DATA_posturas:
	defb 014h,010h,0e5h	; 8c56
	defb 014h,00fh,0e6h	; 8c59
	defb 015h,00eh,0e8h	; 8c5c
	defb 015h,00dh,0e9h	; 8c5f
	defb 016h,00ch,0ech	; 8c62
	defb 016h,00bh,0edh	; 8c65
	defb 016h,00ah,0efh	; 8c68
	defb 017h,009h,0f1h	; 8c6b
	defb 017h,008h,0f2h	; 8c6e
	defb 017h,007h,0f4h	; 8c71
	defb 017h,006h,0f6h	; 8c74
	defb 017h,005h,0f7h	; 8c77
	defb 017h,004h,0f9h	; 8c7a
	defb 017h,003h,0fbh	; 8c7d
	defb 017h,002h,0fch	; 8c80
	defb 017h,001h,0feh	; 8c83
	defb 017h,000h,000h	; 8c86
	defb 016h,0ffh,002h	; 8c89
	defb 016h,0feh,004h	; 8c8c
	defb 016h,0fdh,006h	; 8c8f
	defb 015h,0fch,008h	; 8c92
	defb 015h,0fbh,00ah	; 8c95
	defb 014h,0fah,00ch	; 8c98
	defb 014h,0f9h,00eh	; 8c9b

; ----------------------------------------------------------------------
; DATOS t_zonas: La lista de cada pantalla
;   0x8c9e..0x8ca6  (8 bytes)

; ----------------------------------------------------------------------
; ===== LAS ZONAS =====
; ----------------------------------------------------------------------
DATA_t_zonas:
	defw 08ca6h,08cbbh,08cd0h,08cddh	; 8c9e  -> DATA_zonas_1 DATA_zonas_2 DATA_zonas_3 DATA_zonas_4

; ----------------------------------------------------------------------
; DATOS zonas_1: Pantalla 1: bandas de alto (desde, hasta) y la lista de
;   columnas de cada una. FF, el final
;   0x8ca6..0x8cbb  (21 bytes)
DATA_zonas_1:
	defb 023h,026h	; 8ca6
	defw 08d32h	; 8ca8  -> DATA_columnas_1_35
	defb 021h,027h	; 8caa
	defw 08cfeh	; 8cac  -> DATA_columnas_1_33
	defb 02ch,036h	; 8cae
	defw 08d4eh	; 8cb0  -> DATA_columnas_1_44
	defb 078h,07bh	; 8cb2
	defw 08d71h	; 8cb4  -> DATA_columnas_1_120
	defb 0a6h,0b0h	; 8cb6
	defw 08d55h	; 8cb8  -> DATA_columnas_1_166
	defb 0ffh	; 8cba

; ----------------------------------------------------------------------
; DATOS zonas_2: Pantalla 2: bandas de alto (desde, hasta) y la lista de
;   columnas de cada una. FF, el final
;   0x8cbb..0x8cd0  (21 bytes)
DATA_zonas_2:
	defb 006h,010h	; 8cbb
	defw 08d5ch	; 8cbd  -> DATA_columnas_2_6
	defb 02bh,02eh	; 8cbf
	defw 08d39h	; 8cc1  -> DATA_columnas_2_43
	defb 072h,075h	; 8cc3
	defw 08d84h	; 8cc5  -> DATA_columnas_2_114
	defb 082h,085h	; 8cc7
	defw 08d8bh	; 8cc9  -> DATA_columnas_2_130
	defb 0b3h,0b6h	; 8ccb
	defw 08dach	; 8ccd  -> DATA_columnas_2_179
	defb 0ffh	; 8ccf

; ----------------------------------------------------------------------
; DATOS zonas_3: Pantalla 3: bandas de alto (desde, hasta) y la lista de
;   columnas de cada una. FF, el final
;   0x8cd0..0x8cdd  (13 bytes)
DATA_zonas_3:
	defb 020h,028h	; 8cd0
	defw 08d0bh	; 8cd2  -> DATA_columnas_3_32
	defb 040h,043h	; 8cd4
	defw 08d25h	; 8cd6  -> DATA_columnas_3_64
	defb 043h,046h	; 8cd8
	defw 08d40h	; 8cda  -> DATA_columnas_3_67
	defb 0ffh	; 8cdc

; ----------------------------------------------------------------------
; DATOS zonas_4: Pantalla 4: bandas de alto (desde, hasta) y la lista de
;   columnas de cada una. FF, el final
;   0x8cdd..0x8cfe  (33 bytes)
DATA_zonas_4:
	defb 020h,023h	; 8cdd
	defw 08da5h	; 8cdf  -> DATA_columnas_4_32
	defb 025h,02dh	; 8ce1
	defw 08d63h	; 8ce3  -> DATA_columnas_4_37
	defb 026h,02eh	; 8ce5
	defw 08d6ah	; 8ce7  -> DATA_columnas_4_38
	defb 030h,033h	; 8ce9
	defw 08db3h	; 8ceb  -> DATA_columnas_4_48
	defb 038h,03fh	; 8ced
	defw 08d1eh	; 8cef  -> DATA_columnas_4_56
	defb 05bh,05eh	; 8cf1
	defw 08d47h	; 8cf3  -> DATA_columnas_4_91
	defb 082h,085h	; 8cf5
	defw 08d92h	; 8cf7  -> DATA_columnas_4_130
	defb 088h,098h	; 8cf9
	defw 08dbah	; 8cfb  -> DATA_columnas_4_136
	defb 0ffh	; 8cfd

; ----------------------------------------------------------------------
; DATOS columnas_1_33: Pantalla 1, alto de 33 a 38: hasta que columna, y que
;   rutina. FF, el final
;   0x8cfe..0x8d0b  (13 bytes)
DATA_columnas_1_33:
	defb 016h	; 8cfe
	defw 08192h	; 8cff
	defb 01fh	; 8d01
	defw 09324h	; 8d02  -> zona_a_arriba
	defb 030h	; 8d04
	defw 0932bh	; 8d05  -> zona_b_arriba
	defb 040h	; 8d07
	defw 09332h	; 8d08  -> zona_c_arriba
	defb 0ffh	; 8d0a

; ----------------------------------------------------------------------
; DATOS columnas_3_32: Pantalla 3, alto de 32 a 39: hasta que columna, y que
;   rutina. FF, el final
;   0x8d0b..0x8d1e  (19 bytes)
DATA_columnas_3_32:
	defb 050h	; 8d0b
	defw 08192h	; 8d0c
	defb 058h	; 8d0e
	defw 093aah	; 8d0f  -> zona_anilla
	defb 080h	; 8d11
	defw 08192h	; 8d12
	defb 088h	; 8d14
	defw 093aah	; 8d15  -> zona_anilla
	defb 090h	; 8d17
	defw 08192h	; 8d18
	defb 098h	; 8d1a
	defw 093aah	; 8d1b  -> zona_anilla
	defb 0ffh	; 8d1d

; ----------------------------------------------------------------------
; DATOS columnas_4_56: Pantalla 4, alto de 56 a 62: hasta que columna, y que
;   rutina. FF, el final
;   0x8d1e..0x8d25  (7 bytes)
DATA_columnas_4_56:
	defb 088h	; 8d1e
	defw 08192h	; 8d1f
	defb 08fh	; 8d21
	defw 093aah	; 8d22  -> zona_anilla
	defb 0ffh	; 8d24

; ----------------------------------------------------------------------
; DATOS columnas_3_64: Pantalla 3, alto de 64 a 66: hasta que columna, y que
;   rutina. FF, el final
;   0x8d25..0x8d32  (13 bytes)
DATA_columnas_3_64:
	defb 050h	; 8d25
	defw 08192h	; 8d26
	defb 080h	; 8d28
	defw 093c4h	; 8d29  -> zona_a
	defb 08bh	; 8d2b
	defw 093f4h	; 8d2c  -> zona_b
	defb 0a0h	; 8d2e
	defw 09424h	; 8d2f  -> zona_c
	defb 0ffh	; 8d31

; ----------------------------------------------------------------------
; DATOS columnas_1_35: Pantalla 1, alto de 35 a 37: hasta que columna, y que
;   rutina. FF, el final
;   0x8d32..0x8d39  (7 bytes)
DATA_columnas_1_35:
	defb 040h	; 8d32
	defw 08192h	; 8d33
	defb 055h	; 8d35
	defw 094dbh	; 8d36  -> zona_molinete_1
	defb 0ffh	; 8d38

; ----------------------------------------------------------------------
; DATOS columnas_2_43: Pantalla 2, alto de 43 a 45: hasta que columna, y que
;   rutina. FF, el final
;   0x8d39..0x8d40  (7 bytes)
DATA_columnas_2_43:
	defb 050h	; 8d39
	defw 08192h	; 8d3a
	defb 060h	; 8d3c
	defw 094dfh	; 8d3d  -> zona_molinete_2
	defb 0ffh	; 8d3f

; ----------------------------------------------------------------------
; DATOS columnas_3_67: Pantalla 3, alto de 67 a 69: hasta que columna, y que
;   rutina. FF, el final
;   0x8d40..0x8d47  (7 bytes)
DATA_columnas_3_67:
	defb 028h	; 8d40
	defw 08192h	; 8d41
	defb 03fh	; 8d43
	defw 094e3h	; 8d44  -> zona_molinete_3
	defb 0ffh	; 8d46

; ----------------------------------------------------------------------
; DATOS columnas_4_91: Pantalla 4, alto de 91 a 93: hasta que columna, y que
;   rutina. FF, el final
;   0x8d47..0x8d4e  (7 bytes)
DATA_columnas_4_91:
	defb 089h	; 8d47
	defw 08192h	; 8d48
	defb 097h	; 8d4a
	defw 094e7h	; 8d4b  -> zona_molinete_4
	defb 0ffh	; 8d4d

; ----------------------------------------------------------------------
; DATOS columnas_1_44: Pantalla 1, alto de 44 a 53: hasta que columna, y que
;   rutina. FF, el final
;   0x8d4e..0x8d55  (7 bytes)
DATA_columnas_1_44:
	defb 096h	; 8d4e
	defw 08192h	; 8d4f
	defb 0a0h	; 8d51
	defw 09580h	; 8d52  -> zona_hoyo
	defb 0ffh	; 8d54

; ----------------------------------------------------------------------
; DATOS columnas_1_166: Pantalla 1, alto de 166 a 175: hasta que columna, y
;   que rutina. FF, el final
;   0x8d55..0x8d5c  (7 bytes)
DATA_columnas_1_166:
	defb 053h	; 8d55
	defw 08192h	; 8d56
	defb 05dh	; 8d58
	defw 095a5h	; 8d59  -> zona_embudo_1
	defb 0ffh	; 8d5b

; ----------------------------------------------------------------------
; DATOS columnas_2_6: Pantalla 2, alto de 6 a 15: hasta que columna, y que
;   rutina. FF, el final
;   0x8d5c..0x8d63  (7 bytes)
DATA_columnas_2_6:
	defb 053h	; 8d5c
	defw 08192h	; 8d5d
	defb 05dh	; 8d5f
	defw 095a8h	; 8d60  -> L_95A8
	defb 0ffh	; 8d62

; ----------------------------------------------------------------------
; DATOS columnas_4_37: Pantalla 4, alto de 37 a 44: hasta que columna, y que
;   rutina. FF, el final
;   0x8d63..0x8d6a  (7 bytes)
DATA_columnas_4_37:
	defb 011h	; 8d63
	defw 08192h	; 8d64
	defb 01bh	; 8d66
	defw 095b7h	; 8d67  -> zona_hoyo_izq
	defb 0ffh	; 8d69

; ----------------------------------------------------------------------
; DATOS columnas_4_38: Pantalla 4, alto de 38 a 45: hasta que columna, y que
;   rutina. FF, el final
;   0x8d6a..0x8d71  (7 bytes)
DATA_columnas_4_38:
	defb 092h	; 8d6a
	defw 08192h	; 8d6b
	defb 09ch	; 8d6d
	defw 095bbh	; 8d6e  -> zona_hoyo_der
	defb 0ffh	; 8d70

; ----------------------------------------------------------------------
; DATOS columnas_1_120: Pantalla 1, alto de 120 a 122: hasta que columna, y
;   que rutina. FF, el final
;   0x8d71..0x8d84  (19 bytes)
DATA_columnas_1_120:
	defb 010h	; 8d71
	defw 08192h	; 8d72
	defb 01bh	; 8d74
	defw 094b6h	; 8d75  -> zona_lados_1
	defb 028h	; 8d77
	defw 094b6h	; 8d78  -> zona_lados_1
	defb 088h	; 8d7a
	defw 08192h	; 8d7b
	defb 093h	; 8d7d
	defw 094b6h	; 8d7e  -> zona_lados_1
	defb 0a0h	; 8d80
	defw 094b6h	; 8d81  -> zona_lados_1
	defb 0ffh	; 8d83

; ----------------------------------------------------------------------
; DATOS columnas_2_114: Pantalla 2, alto de 114 a 116: hasta que columna, y
;   que rutina. FF, el final
;   0x8d84..0x8d8b  (7 bytes)
DATA_columnas_2_114:
	defb 010h	; 8d84
	defw 08192h	; 8d85
	defb 028h	; 8d87
	defw 094cdh	; 8d88  -> zona_lados_2
	defb 0ffh	; 8d8a

; ----------------------------------------------------------------------
; DATOS columnas_2_130: Pantalla 2, alto de 130 a 132: hasta que columna, y
;   que rutina. FF, el final
;   0x8d8b..0x8d92  (7 bytes)
DATA_columnas_2_130:
	defb 08eh	; 8d8b
	defw 08192h	; 8d8c
	defb 0a0h	; 8d8e
	defw 094cdh	; 8d8f  -> zona_lados_2
	defb 0ffh	; 8d91

; ----------------------------------------------------------------------
; DATOS columnas_4_130: Pantalla 4, alto de 130 a 132: hasta que columna, y
;   que rutina. FF, el final
;   0x8d92..0x8da5  (19 bytes)
DATA_columnas_4_130:
	defb 010h	; 8d92
	defw 08192h	; 8d93
	defb 01ah	; 8d95
	defw 093f4h	; 8d96  -> zona_b
	defb 01eh	; 8d98
	defw 08192h	; 8d99
	defb 028h	; 8d9b
	defw 093c4h	; 8d9c  -> zona_a
	defb 096h	; 8d9e
	defw 08192h	; 8d9f
	defb 0a0h	; 8da1
	defw 09424h	; 8da2  -> zona_c
	defb 0ffh	; 8da4

; ----------------------------------------------------------------------
; DATOS columnas_4_32: Pantalla 4, alto de 32 a 34: hasta que columna, y que
;   rutina. FF, el final
;   0x8da5..0x8dac  (7 bytes)
DATA_columnas_4_32:
	defb 012h	; 8da5
	defw 08192h	; 8da6
	defb 017h	; 8da8
	defw 09763h	; 8da9  -> zona_canal
	defb 0ffh	; 8dab

; ----------------------------------------------------------------------
; DATOS columnas_2_179: Pantalla 2, alto de 179 a 181: hasta que columna, y
;   que rutina. FF, el final
;   0x8dac..0x8db3  (7 bytes)
DATA_columnas_2_179:
	defb 010h	; 8dac
	defw 08192h	; 8dad
	defb 028h	; 8daf
	defw 0977dh	; 8db0  -> zona_curva
	defb 0ffh	; 8db2

; ----------------------------------------------------------------------
; DATOS columnas_4_48: Pantalla 4, alto de 48 a 50: hasta que columna, y que
;   rutina. FF, el final
;   0x8db3..0x8dba  (7 bytes)
DATA_columnas_4_48:
	defb 010h	; 8db3
	defw 08192h	; 8db4
	defb 01ah	; 8db6
	defw 0978bh	; 8db7  -> zona_aviso
	defb 0ffh	; 8db9

; ----------------------------------------------------------------------
; DATOS columnas_4_136: Pantalla 4, alto de 136 a 151: hasta que columna, y
;   que rutina. FF, el final
;   0x8dba..0x8dc1  (7 bytes)
DATA_columnas_4_136:
	defb 088h	; 8dba
	defw 08192h	; 8dbb
	defb 08bh	; 8dbd
	defw 097dah	; 8dbe  -> zona_desvio
	defb 0ffh	; 8dc0

; ======================================================================
; CODIGO 0x8dc1..0x8ed8  (279 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== CUENTAS =====
; ----------------------------------------------------------------------
absolutos:		; L y E, sin signo
	ld a,l			;8dc1
	and a			;8dc2
	jp p,absolutos_e		;8dc3
	neg		;8dc6   ; la columna, positiva
	ld l,a			;8dc8
absolutos_e:
	ld a,e			;8dc9
	and a			;8dca
	ret p			;8dcb
	neg		;8dcc   ; y el alto
	ld e,a			;8dce
	ret			;8dcf
cuadrados:		; HL y DE, los cuadrados de L y E
	ld h,0c8h		;8dd0
	ld d,h			;8dd2
	ld a,(hl)			;8dd3   ; el byte bajo
	inc h			;8dd4
	ld h,(hl)			;8dd5   ; y el alto, 256 mas alla
	ld l,a			;8dd6
	ld a,(de)			;8dd7
	ld c,a			;8dd8
	inc d			;8dd9   ; el segundo cuadrado, su byte alto
	ld a,(de)			;8dda
	ld d,a			;8ddb
	ld e,c			;8ddc
	ret			;8ddd
raiz:		; A = L, la raiz de HL, buscada en la tabla de cuadrados
	xor a			;8dde
	ld b,080h		;8ddf   ; pasos de 128, 64, 32...
	ex de,hl			;8de1
raiz_menos:
	sub b			;8de2   ; un paso menos
	cp 080h		;8de3   ; la segunda vez entra en 8DE4, dentro del cp: `add a,b`
	ld l,a			;8de5
	ld h,0c8h		;8de6
	ld a,e			;8de8   ; lo que falta
	sub (hl)			;8de9   ; el byte bajo
	ld c,a			;8dea
	inc h			;8deb
	ld a,d			;8dec   ; y el alto
	sbc a,(hl)			;8ded
	jr nc,raiz_corta		;8dee   ; se ha quedado corto
	or c			;8df0   ; clavado
	ld a,l			;8df1
	ret z			;8df2
	srl b		;8df3   ; la mitad de paso
	jr nz,raiz_menos		;8df5
	dec a			;8df7   ; el de abajo
	ret			;8df8
raiz_corta:
	or c			;8df9
	ld a,l			;8dfa
	ret z			;8dfb
	srl b		;8dfc   ; la mitad de paso
	jr nz,$-26		;8dfe   ; a 8DE4
	ret			;8e00
angulo:		; A, hacia donde apunta (L, E): 0 a la derecha, 40 arriba, 80 a la izquierda, C0 abajo
	ld a,l			;8e01   ; los dos signos
	rla			;8e02
	ld a,e			;8e03
	rla			;8e04   ; E en el bit 0 y L en el 1
	rla			;8e05
	and 003h		;8e06
	ex af,af'			;8e08   ; guardados
	call absolutos		;8e09   ; sin signo
	ld a,l			;8e0c
	cp e			;8e0d   ; iguales: 45 grados
	jr z,angulo_45		;8e0e
	jr c,angulo_divide		;8e10   ; L tiene que ser el pequeno
	ex de,hl			;8e12
angulo_divide:
	push af			;8e13
	ld bc,00800h		;8e14   ; el pequeno entre el grande, en ocho bits
	ld a,l			;8e17
angulo_bit:
	sla c		;8e18
	add a,a			;8e1a   ; el resto, por dos
	jr c,angulo_resta		;8e1b
	cp e			;8e1d
	jr c,angulo_bit_mas		;8e1e
angulo_resta:
	sub e			;8e20
	inc c			;8e21
angulo_bit_mas:
	djnz angulo_bit		;8e22
	pop af			;8e24
	ld b,0cah		;8e25   ; la tabla de arcotangentes
	ld a,(bc)			;8e27
	jr nc,angulo_signos		;8e28
	sub 040h		;8e2a   ; mas de 45 grados
	neg		;8e2c   ; 90 grados menos
angulo_signos:
	ld c,a			;8e2e
	ex af,af'			;8e2f
	jr z,angulo_menos		;8e30   ; derecha y abajo
	dec a			;8e32
	jr z,angulo_suma		;8e33   ; derecha y arriba
	dec a			;8e35
	ld a,080h		;8e36   ; a la izquierda
	jr z,angulo_suma		;8e38
angulo_menos:
	sub c			;8e3a
	ret			;8e3b
angulo_suma:
	add a,c			;8e3c
	ret			;8e3d
angulo_45:
	and a			;8e3e
	jr z,angulo_nada		;8e3f
	ld a,020h		;8e41   ; 45 grados
	jr angulo_signos		;8e43
angulo_nada:
	ld a,040h		;8e45   ; quieta: hacia arriba
	ret			;8e47
modulo:		; A, la velocidad: la raiz de L por L mas E por E
	call absolutos		;8e48   ; sin signo
	call cuadrados		;8e4b   ; los dos cuadrados
	add hl,de			;8e4e   ; sumados
	call raiz		;8e4f   ; 127 como mucho
	and a			;8e52
	ret p			;8e53   ; menos de 128
	ld a,07fh		;8e54
	ret			;8e56
por:		; HL = A por E, sin signo; A, el byte alto
	ld l,a			;8e57
	xor a			;8e58   ; siempre positivo
	ex af,af'			;8e59
	jr por_ordena		;8e5a
por_con_signo:
	ld l,a			;8e5c
	xor e			;8e5d   ; el signo que saldra
	ex af,af'			;8e5e
	call absolutos		;8e5f   ; sin signo
por_ordena:
	ld a,e			;8e62   ; el pequeno, de multiplicador
	cp l			;8e63
	jr c,por_empieza		;8e64   ; ya lo es
	ex de,hl			;8e66
	ld a,e			;8e67
por_empieza:
	ld e,l			;8e68
	ld h,000h		;8e69
	ld d,h			;8e6b
	ld b,008h		;8e6c   ; ocho bits
por_ceros:
	add a,a			;8e6e   ; los ceros de delante se saltan
	jr c,por_sigue		;8e6f
	djnz por_ceros		;8e71
	ld l,h			;8e73
	jr por_signo		;8e74
por_bit:
	add hl,hl			;8e76
	rla			;8e77   ; el bit siguiente
	jr nc,por_sigue		;8e78
	add hl,de			;8e7a   ; mas el otro
por_sigue:
	djnz por_bit		;8e7b
por_signo:
	ex af,af'			;8e7d
	jp p,por_fin		;8e7e
	xor a			;8e81   ; cambia el signo
	sub l			;8e82   ; el complemento
	ld l,a			;8e83
	sbc a,a			;8e84
	sub h			;8e85
	ld h,a			;8e86
	ret			;8e87
por_fin:
	ld a,h			;8e88
	ret			;8e89
por_de:		; A por E, con el signo de D
	ld l,a			;8e8a
	ld a,d			;8e8b
	and a			;8e8c   ; D trae el signo
	ex af,af'			;8e8d
	jr por_ordena		;8e8e
coseno:		; E, el valor; D, FF si es negativo. Con -64 grados y el seno, que aqui cuenta hacia arriba
	sub 040h		;8e90
seno:
	ld l,a			;8e92   ; la tabla
	ld h,0cbh		;8e93
	ld e,(hl)			;8e95   ; el valor
	ld d,000h		;8e96
	and a			;8e98   ; la segunda mitad de la vuelta es la negativa
	ret m			;8e99
	dec d			;8e9a
	ret			;8e9b
bola_lee:		; L, columna; E, alto
	ld hl,(0e264h)		;8e9c   ; la columna de la bola
	ld a,(0e266h)		;8e9f   ; el alto de la bola
	ld e,a			;8ea2
	ret			;8ea3
bola_a_siguiente:		; Donde esta la bola, con fraccion, a E257 y E259
	ld hl,(0e263h)		;8ea4   ; la columna de la bola, con fraccion
	ld (0e257h),hl		;8ea7   ; la columna siguiente, con fraccion
	ld hl,(0e265h)		;8eaa   ; el alto de la bola, con fraccion
	ld (0e259h),hl		;8ead   ; el alto siguiente, con fraccion
	ret			;8eb0
bola_pon:
	ld a,l			;8eb1
	ld (0e264h),a		;8eb2   ; la columna de la bola
	ld a,e			;8eb5
	ld (0e266h),a		;8eb6   ; el alto de la bola
	ret			;8eb9
siguiente_a_bola:
	ld hl,(0e257h)		;8eba   ; la columna siguiente, con fraccion
	ld (0e263h),hl		;8ebd   ; la columna de la bola, con fraccion
	ld hl,(0e259h)		;8ec0   ; el alto siguiente, con fraccion
	ld (0e265h),hl		;8ec3   ; el alto de la bola, con fraccion
	ret			;8ec6
velocidad_lee:		; L, de lado; E, de alto
	ld hl,(0e267h)		;8ec7   ; la velocidad de lado
	ld a,(0e269h)		;8eca   ; la velocidad de alto
	ld e,a			;8ecd
	ret			;8ece
velocidad_pon:
	ld a,l			;8ecf
	ld (0e267h),a		;8ed0   ; la velocidad de lado
	ld a,e			;8ed3
	ld (0e269h),a		;8ed4   ; la velocidad de alto
	ret			;8ed7

; ----------------------------------------------------------------------
; DATOS repite_arco: Cuantas pendientes seguidas tienen el mismo angulo, de 0
;   a 32: la tabla de 256 arcotangentes, encogida
;   0x8ed8..0x8ef9  (33 bytes)
DATA_repite_arco:
	defb 004h,006h,006h,007h,006h,006h,007h,006h,007h,006h,007h,007h,007h,007h,007h,007h	; 8ed8  ................
	defb 007h,008h,007h,008h,008h,009h,008h,009h,009h,00ah,009h,00ah,00bh,00bh,00bh,00ch	; 8ee8  ................
	defb 006h	; 8ef8

; ----------------------------------------------------------------------
; DATOS cuarto_de_seno: El seno de 0 a 63, por 255: un cuarto de vuelta
;   0x8ef9..0x8f39  (64 bytes)
DATA_cuarto_de_seno:
	defb 000h,006h,00dh,013h,019h,01fh,026h,02ch,032h,038h,03eh,044h,04ah,050h,056h,05ch	; 8ef9  ......&,28>DJPV\
	defb 062h,068h,06dh,073h,079h,07eh,084h,089h,08eh,093h,098h,09dh,0a2h,0a7h,0ach,0b1h	; 8f09  bhmsy~..........
	defb 0b5h,0b9h,0beh,0c2h,0c6h,0cah,0ceh,0d1h,0d5h,0d8h,0dch,0dfh,0e2h,0e5h,0e7h,0eah	; 8f19  ................
	defb 0edh,0efh,0f1h,0f3h,0f5h,0f7h,0f8h,0fah,0fbh,0fch,0fdh,0feh,0ffh,0ffh,0ffh,0ffh	; 8f29  ................

; ======================================================================
; CODIGO 0x8f39..0xa1aa  (4721 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== FIN DE LA BOLA =====
; ----------------------------------------------------------------------
fin_de_bola:		; A: 0, se acabo; FF, sigue otra bola
	ld a,(0e26eh)		;8f39   ; 0, partida; FF, demostracion
	inc a			;8f3c   ; FF en la demostracion
	ret z			;8f3d   ; al titulo
	call cuenta_bono		;8f3e   ; cuenta el bono
	call bolas_de		;8f41   ; las bolas que le quedan
	dec (hl)			;8f44   ; una menos
	call z,pinta_bolas		;8f45   ; pintadas, si era la ultima
	ld hl,0e273h		;8f48   ; las de los dos
	ld e,(hl)			;8f4b
	inc hl			;8f4c
	ld l,(hl)			;8f4d
	ld a,e			;8f4e
	or l			;8f4f   ; el 0 es que no le quedan a ninguno
	jr z,fin_de_partida		;8f50   ; ninguna: fin de la partida
	ld a,(0e27eh)		;8f52   ; si jugaba el 1, se miran las del 2
	and a			;8f55
	jr z,bola_del_otro		;8f56
	ex de,hl			;8f58
bola_del_otro:
	ld a,l			;8f59   ; al otro le quedan?
	and a			;8f5a
	jr z,bola_otra		;8f5b   ; no: sigue el mismo
	ld hl,0e27eh		;8f5d   ; cambia de jugador
	ld a,(hl)			;8f60
	xor 001h		;8f61   ; 0 o 1
	ld (hl),a			;8f63
	call pinta_jugador		;8f64   ; sus puntos
bola_otra:
	ld b,03ch		;8f67   ; un segundo
	call espera_b		;8f69   ; se ve la mesa parada
	xor a			;8f6c
	dec a			;8f6d   ; FF
	ret			;8f6e
fin_de_partida:
	ld b,01eh		;8f6f   ; medio segundo
	call espera_b		;8f71
	ld b,002h		;8f74   ; los dos jugadores
	ld de,0e29ah		;8f76   ; los puntos del 1, y detras los del 2
record:
	push bc			;8f79
	push de			;8f7a
	call record_nivel		;8f7b   ; el record de este nivel
	pop de			;8f7e
	ld b,003h		;8f7f   ; tres bytes
	xor a			;8f81
record_compara:
	ld a,(de)			;8f82   ; puntos menos record
	inc de			;8f83
	sbc a,(hl)			;8f84   ; cifra a cifra
	inc hl			;8f85
	daa			;8f86
	djnz record_compara		;8f87
	jr c,record_otro		;8f89   ; no lo supera
	push de			;8f8b
	ld b,003h		;8f8c   ; los tres bytes, desde el mas alto
record_copia:
	dec de			;8f8e
	dec hl			;8f8f
	ld a,(de)			;8f90
	ld (hl),a			;8f91
	djnz record_copia		;8f92   ; encima del record
	pop de			;8f94
record_otro:
	pop bc			;8f95
	djnz record		;8f96   ; y el otro jugador
	call pinta_record		;8f98   ; el record, pintado
	ld de,0b9d7h		;8f9b   ; dos letras que faltan en el dibujo de la mesa: M y V
	call carga_letras		;8f9e
	call carga_letras		;8fa1
	ld de,0a466h		;8fa4   ; y el color de las letras del aviso
	ld ix,(0f3c9h)		;8fa7   ; la tabla de colores
	call carga_en		;8fab
	call carga_en		;8fae
	ld de,0bdc7h		;8fb1   ; "GAME OVER"
	ld hl,00926h		;8fb4   ; encima de CLOSE TO THE EDGE
	call pinta		;8fb7
	ld a,020h		;8fba   ; su musica
	call suena		;8fbc
	ld b,0b4h		;8fbf   ; tres segundos
	call espera_b		;8fc1
	xor a			;8fc4   ; 0
	ret			;8fc5

; ----------------------------------------------------------------------
; ===== EL TITULO Y EL MENU =====
; ----------------------------------------------------------------------
titulo:		; A: 0 si se pulsa un boton; FF si pasan 900 cuadros
	call pantalla_titulo		;8fc6   ; el dibujo
	ld hl,(0f3c9h)		;8fc9   ; el color de las letras
	ld de,00808h		;8fcc
	add hl,de			;8fcf   ; la segunda franja de la pantalla: de la fila 8 a la 15
	ld de,0a430h		;8fd0   ; una casilla, ocho bytes
	ld c,01bh		;8fd3   ; veintisiete letras
	call ocho_veces		;8fd5
	ld de,0bd05h		;8fd8   ; los creditos
	ld hl,00184h		;8fdb   ; fila 12
	call pinta		;8fde
	ld bc,00384h		;8fe1   ; quince segundos
titulo_espera:
	push bc			;8fe4
	call espera		;8fe5   ; un cuadro
	call botones		;8fe8   ; los tres botones
	pop bc			;8feb
	ld a,000h		;8fec   ; no hay nada pulsado
	ret p			;8fee   ; pulsado
	dec bc			;8fef
	ld a,c			;8ff0   ; 900
	or b			;8ff1
	jr nz,titulo_espera		;8ff2
	dec a			;8ff4   ; FF
	ret			;8ff5
menu:		; Jugadores y nivel. A: 0 si se empieza; FF si pasan 900 cuadros sin tocar nada
	xor a			;8ff6
	ld (0e26eh),a		;8ff7   ; 0, partida; FF, demostracion
	dec a			;8ffa   ; que un mando ya pulsado no cuente
	ld (0e27bh),a		;8ffb   ; la direccion de antes
	ld de,0bd8fh		;8ffe   ; los letreros
	ld hl,001c5h		;9001
	call pinta		;9004
	ld bc,00384h		;9007   ; quince segundos
menu_cuadro:
	push bc			;900a
	ld a,(0e270h)		;900b   ; el nivel
	ld e,a			;900e
	ld d,000h		;900f
	ld hl,0a43fh		;9011   ; su nombre
	add hl,de			;9014   ; nueve letras por nombre
	ld e,(hl)			;9015
	ld hl,0a443h		;9016
	add hl,de			;9019
	ex de,hl			;901a
	ld hl,00195h		;901b   ; fila 12, a la derecha
	call pinta		;901e   ; pintado
	ld a,(0e26fh)		;9021   ; uno o dos jugadores
	ld l,0c0h		;9024   ; la bola senala
	ld e,073h		;9026   ; la fila de uno
	and a			;9028   ; uno?
	jr z,menu_bola		;9029
	ld e,083h		;902b   ; o la de dos
menu_bola:
	call bola_pon		;902d   ; la bola, de flecha
	call cuadro_bola		;9030   ; un cuadro
	call mando_direccion		;9033   ; el mando
	cp 001h		;9036   ; arriba
	jr z,menu_jugadores		;9038
	cp 005h		;903a   ; o abajo
	jr nz,menu_nivel		;903c
menu_jugadores:
	ld hl,0e26fh		;903e   ; 0, un jugador; 1, dos
	ld a,(hl)			;9041
	xor 001h		;9042   ; uno o dos
	jr menu_pon		;9044   ; cambia
menu_nivel:
	ld hl,0e270h		;9046   ; el nivel
	cp 003h		;9049   ; a la derecha, mas dificil
	jr nz,menu_nivel_menos		;904b   ; a la derecha?
	ld a,(hl)			;904d   ; el ultimo
	cp 003h		;904e
	jr z,menu_otra_vez		;9050   ; ya es el mas dificil
	inc a			;9052
	jr menu_pon		;9053
menu_nivel_menos:
	cp 007h		;9055   ; a la izquierda, mas facil
	jr nz,menu_boton		;9057   ; a la izquierda?
	ld a,(hl)			;9059
	dec a			;905a
	jp m,menu_otra_vez		;905b   ; ya es el primero
menu_pon:
	ld (hl),a			;905e   ; el nuevo
menu_otra_vez:
	pop hl			;905f   ; la cuenta empieza de nuevo, en diez segundos
	ld hl,00258h		;9060
	push hl			;9063   ; la cuenta, cambiada en la pila
	ld a,00ah		;9064   ; el ruido de mover un flipper
	call suena		;9066
menu_boton:
	call botones		;9069   ; un boton?
	pop bc			;906c   ; 0
	ret p			;906d   ; si
	dec bc			;906e
	ld a,b			;906f   ; siguen los 15 segundos
	or c			;9070
	jr nz,menu_cuadro		;9071
	dec a			;9073   ; FF
	ret			;9074

; ----------------------------------------------------------------------
; ===== LOS MANDOS DE LOS FLIPPERS =====
; ----------------------------------------------------------------------
mueve_flippers:		; Un paso de los dos flippers
	ld hl,0cd44h		;9075   ; la postura del primero
	ld (0cca3h),hl		;9078   ; un puntero de paso
	ld c,000h		;907b   ; el izquierdo, con la llamada; el derecho, siguiendo de largo
	call mueve_flipper		;907d
	ld c,001h		;9080   ; y ahora el derecho, hasta el ret
mueve_flipper:		; C: 0, el izquierdo; 1, el derecho
	ld b,000h		;9082
	ld a,(0cc8dh)		;9084   ; se ha perdido la bola?
	dec a			;9087
	cp 05ah		;9088   ; los ultimos 90 cuadros, los flippers no obedecen
	jr c,flipper_sube		;908a
	call mando		;908c   ; pulsado?
flipper_sube:
	ld e,b			;908f
	ld hl,0e28bh		;9090   ; su postura, de 0, abajo, a 20, arriba
	add hl,bc			;9093   ; el suyo
	ld a,(hl)			;9094
	jr z,flipper_arriba		;9095   ; pulsado: sube
	and a			;9097   ; ya esta abajo
	jr z,flipper_pinta		;9098
	dec a			;909a   ; un paso menos
	ld (hl),a			;909b
	dec e			;909c   ; bajando
	ld hl,0e279h		;909d   ; el siguiente golpe volvera a sonar
	add hl,bc			;90a0   ; sin sonar
	ld (hl),000h		;90a1
	jr flipper_pinta		;90a3   ; a pintar
flipper_arriba:
	cp 014h		;90a5   ; arriba del todo
	jr z,flipper_pinta		;90a7
	inc a			;90a9   ; un paso mas
	ld (hl),a			;90aa
	inc e			;90ab   ; subiendo
	ld hl,0e279h		;90ac   ; sonaba ya?
	add hl,bc			;90af
	ld d,(hl)			;90b0   ; si ya habia sonado
	ld (hl),e			;90b1
	inc d			;90b2   ; era 0?
	dec d			;90b3
	jr nz,flipper_pinta		;90b4   ; ya sonaba: nada
	push bc			;90b6
	ld d,a			;90b7
	push de			;90b8
	ld a,00ah		;90b9   ; el golpe
	call suena		;90bb   ; 10, el flipper
	pop de			;90be
	pop bc			;90bf
	ld a,d			;90c0
flipper_pinta:
	ex af,af'			;90c1
	ld a,e			;90c2   ; la direccion, para la postura
	ex af,af'			;90c3
	ld b,001h		;90c4
	call postura		;90c6   ; su postura, para los choques
	and a			;90c9   ; quieto?
	ld d,a			;90ca
	ld e,b			;90cb
	jp p,flipper_dibujo		;90cc
	ld e,002h		;90cf   ; bajando: los otros dos dibujos
flipper_dibujo:
	ex af,af'			;90d1
	inc d			;90d2
	srl d		;90d3   ; al subir se cambia un paso despues
	sub d			;90d5   ; la postura en que cambia el dibujo
	cp 006h		;90d6   ; a un tercio
	jr z,flipper_dibujo_que		;90d8
	cp 00fh		;90da   ; y a tres cuartos; los demas pasos no cambian el dibujo
	ret nz			;90dc
	inc e			;90dd
flipper_dibujo_que:
	inc e			;90de
	ld a,e			;90df   ; de 0 a 3
	and 003h		;90e0
flipper_a_la_mesa:		; El dibujo A del flipper C (0, izquierdo), en las cuatro pantallas a la vez
	ld e,b			;90e2
	ld d,b			;90e3
	bit 0,a		;90e4   ; los de en medio van una fila mas abajo
	jr z,flipper_a_la_mesa_ya		;90e6
	ld e,020h		;90e8   ; 32 casillas: una fila
flipper_a_la_mesa_ya:
	push de			;90ea
	ld e,a			;90eb   ; por seis
	add a,a			;90ec   ; seis casillas por dibujo
	add a,e			;90ed
	add a,a			;90ee
	ld e,a			;90ef
	ld hl,0a1aah		;90f0   ; los del izquierdo
	ld a,c			;90f3   ; el derecho?
	and a			;90f4
	jr z,flipper_casillas		;90f5
	ld hl,0a1c2h		;90f7   ; los del derecho
flipper_casillas:
	add hl,de			;90fa
	ld (0cca3h),hl		;90fb   ; de donde sale
	pop bc			;90fe
	ld hl,0a1dah		;90ff   ; en que casilla, en cada pantalla
	jr z,flipper_pantalla		;9102
	ld hl,0a1e2h		;9104   ; las del derecho
flipper_pantalla:
	ld a,(hl)			;9107
	inc hl			;9108
	add a,c			;9109   ; mas la fila de mas
	ld e,a			;910a
	ld a,000h		;910b   ; con acarreo
	adc a,(hl)			;910d
	inc hl			;910e
	ld d,a			;910f
	push de			;9110
	ld a,b			;9111
	exx			;9112
	add a,a			;9113   ; donde empieza esa pantalla en la mesa
	ld c,a			;9114
	ld b,000h		;9115   ; dos bytes por pantalla
	ld hl,0a1eah		;9117
	add hl,bc			;911a
	ld e,(hl)			;911b
	inc hl			;911c
	ld d,(hl)			;911d
	pop hl			;911e
	add hl,de			;911f   ; el sitio
	ex de,hl			;9120
	ld hl,(0cca3h)		;9121   ; tres casillas
	ld c,003h		;9124
	ldir		;9126
	ex de,hl			;9128
	ld c,01dh		;9129   ; y otras tres, debajo
	add hl,bc			;912b
	ex de,hl			;912c
	ld c,003h		;912d
	ldir		;912f   ; las de abajo
	exx			;9131
	ld a,(0cc8bh)		;9132   ; es la pantalla que se ve?
	cp b			;9135
	jr nz,flipper_pantalla_otra		;9136   ; no: solo en la mesa
	push de			;9138
	exx			;9139
	pop de			;913a
	ld hl,(0f3c7h)		;913b   ; si: tambien en la VRAM
	add hl,de			;913e   ; a la VRAM
	ex de,hl			;913f
	ld hl,(0cca3h)		;9140   ; un puntero de paso
	ld c,003h		;9143   ; tres casillas
	push de			;9145
	push hl			;9146
	call 0005ch		;9147   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop de			;914a
	pop hl			;914b
	ld bc,00020h		;914c   ; la fila de debajo
	add hl,bc			;914f
	ex de,hl			;9150
	ld c,003h		;9151   ; las tres de debajo
	add hl,bc			;9153
	call 0005ch		;9154   ; BIOS LDIRVM - Block transfers to VRAM from memory
	exx			;9157
flipper_pantalla_otra:
	inc b			;9158
	ld a,b			;9159   ; la siguiente
	cp 004h		;915a   ; cuatro pantallas
	jr nz,flipper_pantalla		;915c
	ret			;915e

; ----------------------------------------------------------------------
; ===== EL MUELLE =====
; ----------------------------------------------------------------------
muelle:		; Espera a que se apriete y se suelte el mando derecho. A, la velocidad de salida hacia arriba
	ld a,003h		;915f   ; tres pantallas de una vez, al subir
	ld (0e26ch),a		;9161   ; las pantallas que faltan por subir
muelle_espera:
	call cuadro_relojes		;9164   ; los relojes no se paran
	ld c,001h		;9167   ; el mando derecho
	call mando		;9169
	jr nz,muelle_espera		;916c
	ld b,01fh		;916e   ; lo que falta para apretarlo del todo
muelle_aprieta:
	ld a,b			;9170
	and a			;9171
	jr z,muelle_cuadro		;9172   ; a tope
	dec a			;9174
	ld b,a			;9175   ; el tope es 0
	jr z,muelle_cuadro		;9176
	and 007h		;9178   ; cada ocho cuadros, otro dibujo
	jr nz,muelle_cuadro		;917a
	call muelle_pinta		;917c   ; se encoge
muelle_cuadro:
	push bc			;917f
	call cuadro_relojes		;9180   ; un cuadro
	pop bc			;9183
	call mando		;9184
	jr z,muelle_aprieta		;9187   ; mientras no se suelte
	push bc			;9189
	srl b		;918a   ; cuanto se ha apretado
	ld a,00fh		;918c
	sub b			;918e
	cp 003h		;918f   ; tres como poco
	jr nc,muelle_sonido		;9191
	ld a,003h		;9193   ; que se oiga algo
muelle_sonido:
	sub 002h		;9195   ; lo que dura el sonido, segun la fuerza
	ld c,a			;9197
	ld a,004h		;9198   ; el lanzamiento
	call suena		;919a
	pop bc			;919d
	push bc			;919e
muelle_vuelve:
	ld a,b			;919f
	add a,008h		;91a0   ; se estira, un dibujo por cuadro
	and 0f8h		;91a2
	cp 021h		;91a4   ; ya estirado
	jr nc,muelle_fin		;91a6
	ld b,a			;91a8
	call muelle_pinta		;91a9   ; un dibujo mas alto
	call cuadro_bola		;91ac   ; a la vista
	jr muelle_vuelve		;91af
muelle_fin:
	pop bc			;91b1
	ld a,b			;91b2   ; de 129 a 191: con signo, de -127 a -65
	add a,a			;91b3
	add a,081h		;91b4   ; mas 129
	ret			;91b6
muelle_pinta:		; Los tres sprites del muelle, segun B
	push bc			;91b7
	ld a,b			;91b8
	and 038h		;91b9   ; cuatro alturas
	rra			;91bb   ; seis bytes cada una
	ld e,a			;91bc
	rra			;91bd   ; mitad mas cuarto: de seis en seis
	add a,e			;91be
	ld e,a			;91bf
	ld d,000h		;91c0
	ld hl,0a1f4h		;91c2
	add hl,de			;91c5
	ex de,hl			;91c6   ; en DE
	ld hl,(0f3cdh)		;91c7   ; los atributos de los sprites
	ld bc,00048h		;91ca   ; desde el sprite 18
	add hl,bc			;91cd
	ld b,006h		;91ce
muelle_sprite:
	ld a,(de)			;91d0   ; un byte
	inc de			;91d1
	call 0004dh		;91d2   ; BIOS WRTVRM - Writes data in VRAM | alto y dibujo
	inc hl			;91d5   ; cada sprite, cuatro
	inc hl			;91d6
	djnz muelle_sprite		;91d7
	pop bc			;91d9
	ret			;91da

; ----------------------------------------------------------------------
; ===== CAMBIO DE PANTALLA =====
; ----------------------------------------------------------------------
pantalla_sube:
	ld c,000h		;91db
	jr pantalla_cambia		;91dd
pantalla_baja:
	ld c,001h		;91df
pantalla_cambia:		; C: 0, hacia arriba; 1, hacia abajo. La mesa se corre fila a fila
	ld a,e			;91e1
	sub 004h		;91e2   ; la fila de la bola
	rra			;91e4
	rra			;91e5   ; entre ocho
	rra			;91e6
	and 01fh		;91e7
	cp 01eh		;91e9   ; por encima de la pantalla
	jr c,pantalla_bola		;91eb   ; hasta la fila 29
	sub 020h		;91ed   ; menos 32: negativa
	neg		;91ef
pantalla_bola:
	ld b,a			;91f1
	ld a,(0e26ch)		;91f2   ; recien lanzada?
	and a			;91f5
	jr z,pantalla_bola_fila		;91f6
	ld a,014h		;91f8   ; entonces, contada desde la fila 20
	jr pantalla_bola_pon		;91fa
pantalla_bola_fila:
	ld a,(0e26bh)		;91fc   ; la fila de arriba
pantalla_bola_pon:
	add a,b			;91ff   ; la fila en la mesa
	ld (0e38bh),a		;9200   ; la fila de los dos sprites de la bola, en la mesa
	ld (0e38dh),a		;9203   ; la fila del brillo
	ld a,e			;9206
	and 007h		;9207
	ld (0e38ch),a		;9209   ; y los puntos que sobran
	ld (0e38eh),a		;920c   ; los puntos que sobran
	ld a,e			;920f
	ld b,0a0h		;9210   ; 160 puntos: lo que mide una pantalla
	inc c			;9212
	dec c			;9213
	jr nz,$+4		;9214   ; a 9218, dentro del cp: `sub b`
	add a,b			;9216
	cp 090h		;9217
	ld e,a			;9219   ; el nuevo alto
	call bola_pon		;921a   ; ahi se queda
pantalla_corre:
	ld b,014h		;921d   ; veinte filas
	ld hl,0e26bh		;921f   ; la fila que hay arriba en la pantalla
pantalla_fila:
	inc c			;9222   ; arriba o abajo
	dec c			;9223
	jr nz,$+4		;9224   ; a 9228, dentro del cp: `inc (hl)`
	dec (hl)			;9226
	cp 034h		;9227
	call pinta_mesa		;9229   ; la mesa, desde esa fila
	djnz pantalla_fila		;922c
	ld hl,0cc8bh		;922e   ; y la pantalla en que esta la bola
	inc c			;9231
	dec c			;9232
	jr nz,$+4		;9233   ; a 9237: `inc (hl)`
	dec (hl)			;9235
	cp 034h		;9236
	ld hl,0e26ch		;9238   ; lanzada, quedan mas pantallas?
	ld a,(hl)			;923b
	dec a			;923c
	jp m,pantalla_datos		;923d   ; no queda ninguna
	ld (hl),a			;9240
	jr nz,pantalla_corre		;9241   ; otras veinte filas
pantalla_datos:		; El mapa y las zonas de la pantalla CC8B
	ld a,(0cc8bh)		;9243   ; la pantalla, de 0 a 3
	ld c,a			;9246   ; de 0 a 3
	add a,a			;9247
	ld e,a			;9248
	ld d,000h		;9249
	ld hl,0a1f2h		;924b   ; donde empieza en el mapa de choques
	add hl,de			;924e
	ld a,(hl)			;924f   ; la direccion
	inc hl			;9250
	ld h,(hl)			;9251
	ld l,a			;9252
	ld (0cca7h),hl		;9253   ; donde empieza la pantalla en el mapa
	ld hl,08c9eh		;9256   ; sus zonas
	add hl,de			;9259
	ld a,(hl)			;925a   ; la direccion
	inc hl			;925b
	ld h,(hl)			;925c
	ld l,a			;925d
	ld (0ccabh),hl		;925e   ; las zonas de la pantalla
	jp pon_flippers		;9261   ; y sus flippers
pinta_mesa:		; Las 24 filas que se ven, desde la E26B, y los sprites de la mesa
	exx			;9264
	ld hl,(0e26bh)		;9265   ; la fila que hay arriba en la pantalla
	ld h,000h		;9268   ; 32 casillas por fila
	push hl			;926a   ; la fila, para los sprites
	add hl,hl			;926b
	add hl,hl			;926c   ; por 32
	add hl,hl			;926d
	add hl,hl			;926e
	add hl,hl			;926f
	ld de,0e3ach		;9270   ; desde la columna 1
	add hl,de			;9273
	ex de,hl			;9274   ; en la mesa
	ld hl,(0f3c7h)		;9275   ; la tabla de nombres
	inc hl			;9278   ; en la pantalla, tambien
	ld a,018h		;9279   ; 24 filas
pinta_fila:
	ex af,af'			;927b
	call 00053h		;927c   ; BIOS SETWRT - Enables VDP to write
	ex de,hl			;927f   ; HL, la mesa
	ld a,(00007h)		;9280   ; el puerto del VDP
	ld c,a			;9283
	ld b,016h		;9284   ; 22 casillas
pinta_fila_byte:
	outi		;9286   ; a pelo, sin la BIOS
	jr nz,pinta_fila_byte		;9288
	ld c,00ah		;928a   ; la fila siguiente
	add hl,bc			;928c   ; 32 en cada una
	ex de,hl			;928d
	ld c,020h		;928e   ; al otro lado: la VRAM
	add hl,bc			;9290
	ex af,af'			;9291
	dec a			;9292
	jr nz,pinta_fila		;9293
	ld a,(0e26ch)		;9295   ; recien lanzada?
	cp 002h		;9298   ; con dos pantallas o mas por delante, la bola no se toca
	ex af,af'			;929a
	ld hl,(0f3cdh)		;929b   ; sus atributos
	ld de,0e36bh		;929e   ; la fila de cada sprite
	pop bc			;92a1
	ld b,020h		;92a2   ; los 32
pinta_sprite:
	ld a,(de)			;92a4
	inc de			;92a5   ; que fila
	ex af,af'			;92a6
	jr c,pinta_sprite_fila		;92a7
	ld a,b			;92a9
	sub 00fh		;92aa   ; el 16 y el 17 son la bola
	cp 002h		;92ac
	jr nc,pinta_sprite_fila		;92ae   ; no es la bola
	and a			;92b0
	ex af,af'			;92b1
	jr pinta_sprite_otro		;92b2   ; se la salta
pinta_sprite_fila:
	ex af,af'			;92b4
	sub c			;92b5   ; desde lo alto de la pantalla
	cp 0feh		;92b6   ; dos filas por encima todavia asoma
	jr nc,pinta_sprite_alto		;92b8
	cp 018h		;92ba   ; y por debajo
	jr c,pinta_sprite_alto		;92bc
	ld a,0d1h		;92be   ; 209: fuera de la vista
	jr pinta_sprite_pon		;92c0
pinta_sprite_alto:
	ex de,hl			;92c2
	add a,a			;92c3   ; ocho puntos por fila
	add a,a			;92c4
	add a,a			;92c5
	add a,(hl)			;92c6   ; mas los que sobran
	ex de,hl			;92c7
pinta_sprite_pon:
	call 0004dh		;92c8   ; BIOS WRTVRM - Writes data in VRAM
pinta_sprite_otro:
	inc de			;92cb
	inc hl			;92cc   ; cuatro bytes por sprite
	inc hl			;92cd
	inc hl			;92ce
	inc hl			;92cf
	djnz pinta_sprite		;92d0   ; los 32
	call espera		;92d2   ; un cuadro por fila
	exx			;92d5
	ret			;92d6

; ----------------------------------------------------------------------
; ===== LOS RELOJES DE LA MESA =====
; Veintidos, en E2EC. Los que no valen 0 ni FF bajan uno por cuadro, y se llama a su rutina con lo que queda en A. De 0 a 6, los botones redondos; 7, el marcador; 8 a 11, los molinetes; 12, las gomas; 13, la puerta de arriba; 14 a 16, las frutas; 17, espera entre premios; 18, el borde de la pantalla; 19, A, B y C de arriba; 20, A, B y C de las otras; 21, la bola de mas.
; ----------------------------------------------------------------------
relojes:
	ld bc,00000h		;92d7
	ld hl,0e2ech		;92da   ; el primero
reloj:
	ld a,(hl)			;92dd
	and a			;92de
	jr z,reloj_otro		;92df   ; parado
	cp 0ffh		;92e1   ; FF: no baja, pero avisa en cada cuadro
	jr z,reloj_llama		;92e3
	dec a			;92e5   ; un cuadro menos
	ld (hl),a			;92e6
reloj_llama:
	push bc			;92e7
	push hl			;92e8
	ex de,hl			;92e9   ; DE, el reloj
	ld hl,0a212h		;92ea   ; su rutina
	add hl,bc			;92ed
	ld b,(hl)			;92ee
	inc hl			;92ef   ; la direccion
	ld h,(hl)			;92f0
	ld l,b			;92f1
	ld b,000h		;92f2
	call salta_hl_reloj		;92f4   ; con A y DE puestos
	pop hl			;92f7
	pop bc			;92f8
reloj_otro:
	inc hl			;92f9   ; el siguiente
	inc c			;92fa
	inc c			;92fb
	ld a,c			;92fc   ; BC va de dos en dos
	cp 02ch		;92fd   ; ya estan
	jr nz,reloj		;92ff
	ret			;9301
salta_hl_reloj:
	jp (hl)			;9302
rel_boton:		; Un boton redondo: encendido al empezar, apagado al acabar
	cp 002h		;9303   ; acaba de encenderse?
	jr z,pinta_boton		;9305
	and a			;9307
	ret nz			;9308   ; esperando
pinta_boton:		; A: 0, apagado; si no, encendido. BC, cual, por dos
	ld hl,08b62h		;9309   ; su sitio en el mapa
	add hl,bc			;930c
	ld b,(hl)			;930d   ; el sitio
	inc hl			;930e
	ld h,(hl)			;930f
	ld l,b			;9310
	ld de,0a24dh		;9311   ; los nueve trozos, apagado
	and a			;9314
	jr z,pinta_boton_ya		;9315
	push hl			;9317
	ld a,000h		;9318   ; el golpe del boton
	call suena_segun		;931a   ; el golpe
	pop hl			;931d
	ld de,0a23eh		;931e   ; encendido
pinta_boton_ya:
	jp pinta_mapa		;9321

; ----------------------------------------------------------------------
; ===== LAS RUTINAS DE LAS ZONAS =====
; Las llama `zonas` cuando la bola pisa la suya. BC trae el numero de tramo.
; ----------------------------------------------------------------------
zona_a_arriba:		; Pantalla 1, los tres pasillos de la izquierda: A, B y C
	ld l,004h		;9324   ; A es el bit 2
	ld de,0a25ch		;9326   ; la A encendida
	jr zona_abc_arriba		;9329   ; como las demas
zona_b_arriba:
	ld l,002h		;932b   ; B, el bit 1
	ld de,0a25fh		;932d
	jr zona_abc_arriba		;9330
zona_c_arriba:
	ld l,001h		;9332   ; C, el bit 0
	ld de,0a27ch		;9334
zona_abc_arriba:
	call una_vez		;9337   ; solo al entrar en la zona
	ld a,(0e2ffh)		;933a   ; las tres estan parpadeando?
	and a			;933d
	ret nz			;933e
	ld a,l			;933f
	ld hl,0e280h		;9340   ; las que ya estan
	or (hl)			;9343
	ld (hl),a			;9344
	cp 007h		;9345   ; las tres?
	jr z,zona_abc_completa		;9347
	ld hl,000a1h		;9349   ; donde estan las letras
	sla c		;934c   ; cada una, dos columnas mas alla
	add hl,bc			;934e
	call pinta		;934f   ; se enciende
	ld de,00050h		;9352   ; 500 puntos
	call suma_puntos		;9355   ; al marcador
	ld a,005h		;9358   ; el sonido de los pasillos
	jp suena_segun		;935a
zona_abc_completa:
	ld (hl),000h		;935d   ; otra vez a cero
	ld de,00150h		;935f   ; 1.500 puntos
	call suma_puntos		;9362   ; al marcador
	call bono		;9365   ; uno mas de bono
	ld a,049h		;9368   ; 73 cuadros de parpadeo
	ld (0e2ffh),a		;936a   ; el reloj de A, B y C de arriba
	ld a,005h		;936d   ; el sonido del premio
	call suena_segun		;936f
	ld hl,0e284h		;9372   ; lo que vale el hoyo de al lado, de 0 a 7
	ld a,(hl)			;9375   ; el escalon
	cp 007h		;9376   ; ya vale 50.000
	ret z			;9378
	inc a			;9379
	ld (hl),a			;937a   ; sube
	push af			;937b
	call valor_hoyo		;937c   ; pintado
	pop af			;937f
	cp 007h		;9380   ; acaba de llegar a 50.000?
	ret nz			;9382
	ld hl,0e285h		;9383   ; el EXTRA
	ld a,(hl)			;9386
	and a			;9387   ; ya encendido o ya cobrado?
	ret nz			;9388
	ld (hl),001h		;9389   ; encendido
	ld de,0a3c0h		;938b   ; "EXTRA" donde ponia SCORE
	ld hl,00169h		;938e
	jp pinta		;9391
abc_apagadas:		; Entra con A a 0: A, B y C de arriba, apagadas
	xor a			;9394
rel_abc_arriba:		; El reloj 19: las tres letras parpadean
	ld c,a			;9395
	and 007h		;9396   ; cada ocho cuadros
	ret nz			;9398
	ld de,0a262h		;9399   ; encendidas
	ld hl,000a3h		;939c
	ld a,c			;939f
	and 008h		;93a0   ; ocho si y ocho no
	jr nz,rel_abc_pinta		;93a2
	ld de,0a269h		;93a4   ; apagadas
rel_abc_pinta:
	jp pinta		;93a7
zona_anilla:		; Las cuatro anillas amarillas: abren la puerta de la derecha
	call una_vez		;93aa   ; solo al entrar en la zona
	ld de,00010h		;93ad   ; 100 puntos
	call suma_puntos		;93b0   ; al marcador
	ld a,(0e286h)		;93b3   ; ya esta abierta?
	and a			;93b6   ; 0: cerrada
	jr nz,$+8		;93b7   ; a 93BF: el segundo byte de un ld bc,143E es `ld a,14`
	call desvio_abre		;93b9   ; la abre
	ld a,013h		;93bc   ; sonido 13, y el 14 si ya lo estaba
	ld bc,0143eh		;93be
	jp suena		;93c1
zona_a:		; A de las pantallas 3 y 4
	call una_vez		;93c4   ; solo al entrar en la zona
	ld a,(0e300h)		;93c7   ; parpadeando?
	and a			;93ca
	ret nz			;93cb   ; mientras parpadean, nada
	ld de,0a25ch		;93cc   ; la A encendida
	ld hl,0060bh		;93cf   ; en la pantalla 3
	call pinta		;93d2
	ld de,0a298h		;93d5   ; con su flecha
	ld hl,00690h		;93d8
	call pinta		;93db
	ld de,0a25ch		;93de   ; y en la 4
	ld hl,009a4h		;93e1
	call pinta		;93e4
	ld a,(0e28eh)		;93e7   ; le quedan dianas a la A?
	and a			;93ea
	jr nz,zona_a_bit		;93eb
	call levanta_a		;93ed   ; no: las tres, otra vez en pie
zona_a_bit:
	ld a,001h		;93f0
	jr zona_letra		;93f2
zona_b:		; B
	call una_vez		;93f4   ; solo al entrar en la zona
	ld a,(0e300h)		;93f7   ; el reloj de A, B y C de abajo
	and a			;93fa
	ret nz			;93fb
	ld de,0a25fh		;93fc   ; la B encendida
	ld hl,00610h		;93ff   ; en la 3
	call pinta		;9402   ; encendida
	ld de,0a29ch		;9405
	ld hl,0064eh		;9408   ; la flecha
	call pinta		;940b
	ld de,0a25fh		;940e
	ld hl,009a2h		;9411   ; y en la 4
	call pinta		;9414   ; encendida
	ld a,(0e28fh)		;9417   ; sus dianas
	and a			;941a
	jr nz,zona_b_bit		;941b
	call levanta_b		;941d
zona_b_bit:
	ld a,002h		;9420
	jr zona_letra		;9422
zona_c:		; C
	call una_vez		;9424   ; solo al entrar en la zona
	ld a,(0cc8bh)		;9427   ; en la pantalla de abajo?
	cp 003h		;942a
	jr nz,zona_c_enciende		;942c
	ld a,0ffh		;942e   ; la bola va por la puerta: que se cierre al pasar
	ld (0e286h),a		;9430   ; el desvio: 0, cerrado
zona_c_enciende:
	ld a,(0e300h)		;9433   ; el reloj de A, B y C de abajo
	and a			;9436
	ret nz			;9437
	ld de,0a27ch		;9438   ; la C encendida
	ld hl,00612h		;943b   ; en la 3
	call pinta		;943e   ; encendida
	ld de,0a2a2h		;9441
	ld hl,00649h		;9444   ; la flecha
	call pinta		;9447
	ld de,0a27ch		;944a
	ld hl,009b3h		;944d   ; y en la 4
	call pinta		;9450   ; encendida
	ld a,(0e290h)		;9453   ; sus dianas
	and a			;9456
	jr nz,zona_c_bit		;9457
	call levanta_c		;9459
zona_c_bit:
	ld a,004h		;945c
zona_letra:
	push af			;945e
	ld a,005h		;945f   ; el sonido
	call suena_segun		;9461
	pop af			;9464   ; el bit de la letra
	push af			;9465
	ld hl,0e282h		;9466   ; estas ya no se apagan hasta que se pierde la bola: dan bono con sus dianas
	or (hl)			;9469   ; mas las que habia
	ld (hl),a			;946a
	pop af			;946b
	dec hl			;946c   ; y estas son las que faltan para el premio
	or (hl)			;946d
	ld (hl),a			;946e
	cp 007h		;946f   ; las tres?
	jr nz,zona_letra_puntos		;9471
	ld (hl),000h		;9473   ; a cero
	ld a,049h		;9475   ; 73 cuadros de parpadeo
	ld (0e300h),a		;9477   ; el reloj de A, B y C de abajo
	call multiplicador		;947a   ; el multiplicador sube
zona_letra_puntos:
	ld de,00050h		;947d   ; 500 puntos
	ld a,(0cc8bh)		;9480   ; la pantalla, de 0 a 3
	cp 002h		;9483   ; en la pantalla 3, solo los puntos
	jr z,zona_letra_suma		;9485
	call bono		;9487   ; en la 4, tambien uno de bono
	ld de,00050h		;948a
zona_letra_suma:
	jp suma_puntos		;948d   ; al marcador
abc_abajo_apagadas:		; Entra con A a 0
	xor a			;9490
rel_abc_abajo:		; El reloj 20: las letras de las pantallas 3 y 4
	ld c,a			;9491
	and 007h		;9492   ; cada ocho cuadros
	ret nz			;9494
	ld de,0a276h		;9495   ; encendidas, en la 3
	ld hl,0060bh		;9498
	ld a,c			;949b   ; ocho si y ocho no
	and 008h		;949c
	push af			;949e
	jr nz,rel_abc_abajo_pinta		;949f
	ld de,0a27fh		;94a1   ; apagadas
rel_abc_abajo_pinta:
	call pinta		;94a4
	ld de,0a288h		;94a7   ; y en la 4
	ld hl,009a2h		;94aa
	pop af			;94ad
	jr nz,rel_abc_abajo_4		;94ae
	ld de,0a290h		;94b0   ; apagadas
rel_abc_abajo_4:
	jp pinta		;94b3
zona_lados_1:		; Pantalla 1: los dos pasillos de cada lado de los flippers
	call una_vez		;94b6   ; solo al entrar en la zona
	ld a,c			;94b9   ; los de fuera?
	cp 001h		;94ba   ; el tramo 1 es el de mas a la izquierda
	jr z,zona_lados_fuera		;94bc
	cp 005h		;94be
	jr nz,zona_lados_puntos		;94c0
zona_lados_fuera:
	call hoyo_cierra		;94c2   ; el hoyo, cerrado otra vez
	call levanta_0		;94c5   ; y sus dos dianas, en pie
	call bono		;94c8   ; uno de bono
	jr zona_lados_puntos		;94cb
zona_lados_2:		; Pantalla 2: los pasillos de los lados
	call una_vez		;94cd   ; solo al entrar en la zona
zona_lados_puntos:
	ld de,00050h		;94d0   ; 500 puntos
	call suma_puntos		;94d3   ; al marcador
	ld a,005h		;94d6   ; el sonido
	jp suena_segun		;94d8
zona_molinete_1:		; Los molinetes, uno por pantalla
	ld c,000h		;94db
	jr zona_molinete		;94dd
zona_molinete_2:
	ld c,001h		;94df
	jr zona_molinete		;94e1
zona_molinete_3:
	ld c,002h		;94e3
	jr zona_molinete		;94e5
zona_molinete_4:
	ld c,003h		;94e7
zona_molinete:
	call una_vez		;94e9   ; solo al entrar en la zona
	ld b,000h		;94ec
	ld hl,0e2f4h		;94ee   ; los relojes 8 a 11
	add hl,bc			;94f1
	ld (hl),002h		;94f2   ; a girar
	sla c		;94f4   ; cuatro bytes por molinete
	sla c		;94f6
	ld hl,0e305h		;94f8   ; hacia donde
	add hl,bc			;94fb
	push hl			;94fc
	call velocidad_lee		;94fd   ; la velocidad de la bola
	pop hl			;9500
	ld a,e			;9501
	and a			;9502
	jp p,L_950B		;9503   ; subiendo?
	neg		;9506   ; sin signo
	ld (hl),0ffh		;9508   ; gira al reves
	ld bc,00136h		;950a   ; escondido en el ld bc, en 950B: `ld (hl),1`
	dec hl			;950d   ; lo que corre
	dec hl			;950e
	add a,a			;950f   ; el doble que la bola
	jr c,molinete_tope		;9510
	add a,01eh		;9512   ; y 30 mas
	jr nc,molinete_pon		;9514
molinete_tope:
	ld a,0feh		;9516
molinete_pon:
	ld (hl),a			;9518   ; la velocidad del giro
	ret			;9519
rel_molinete:		; Los relojes 8 a 11
	and a			;951a
	ret nz			;951b
	ld a,002h		;951c   ; otra vez dentro de dos cuadros
	ld (de),a			;951e
	sla c		;951f   ; cuatro bytes por molinete
	ld hl,0e2e6h		;9521   ; los datos de los molinetes
	add hl,bc			;9524
	ld a,(hl)			;9525   ; lo que va por el dibujo que toca
	dec hl			;9526
	dec hl			;9527
	dec hl			;9528
	and a			;9529   ; solo se frena con el dibujo 0
	jr nz,molinete_gira		;952a
	ld a,(hl)			;952c   ; se va frenando: ocho menos
	sub 008h		;952d
	ld (hl),a			;952f
	jr nc,molinete_minimo		;9530
	xor a			;9532   ; parado
	ld (de),a			;9533
	ld a,01fh		;9534   ; silencio
	jp suena		;9536
molinete_minimo:
	cp 008h		;9539
	jr nc,molinete_suena		;953b   ; a ese paso ya no
	ld (hl),007h		;953d   ; lo justo para acabar la vuelta
molinete_gira:
	ld a,(hl)			;953f
molinete_suena:
	push bc			;9540
	push hl			;9541
	cpl			;9542   ; cuanto mas deprisa, mas corta la nota
	rra			;9543   ; entre 16
	rra			;9544
	rra			;9545
	rra			;9546
	and 00fh		;9547
	add a,005h		;9549
	ld (0eeb2h),a		;954b   ; la duracion que ponen otros
	ld a,002h		;954e
	call suena_segun		;9550   ; el ruido del molinete
	pop hl			;9553
	pop bc			;9554
	ld a,(hl)			;9555   ; la velocidad se va sumando
	inc hl			;9556
	add a,(hl)			;9557   ; lo que va sumado
	ld (hl),a			;9558
	ret nc			;9559   ; y cada vez que se pasa de 255, otro dibujo
	inc hl			;955a
	ld a,(hl)			;955b
	inc hl			;955c
	add a,(hl)			;955d   ; hacia un lado o el otro
	and 003h		;955e   ; cuatro dibujos
	ld (hl),a			;9560
	jr nz,molinete_pinta		;9561   ; una vuelta entera?
	push af			;9563
	push bc			;9564
	ld de,00003h		;9565   ; 30 puntos
	call suma_puntos		;9568   ; al marcador
	pop bc			;956b
	pop af			;956c
molinete_pinta:
	ld hl,0ffe2h		;956d   ; su sprite, del 0 al 3
	add hl,bc			;9570   ; el tercer byte de su sprite
	ex de,hl			;9571
	add a,c			;9572
	ld c,a			;9573
	ld hl,0a298h		;9574   ; los cuatro dibujos de ese molinete
	add hl,bc			;9577
	ld a,(hl)			;9578
	ld hl,(0f3cdh)		;9579   ; la tabla de sprites
	add hl,de			;957c
	jp 0004dh		;957d   ; BIOS WRTVRM - Writes data in VRAM | cambiado
zona_hoyo:		; Pantalla 1: el hoyo negro de la derecha
	call una_vez		;9580   ; solo al entrar en la zona
	call bono		;9583   ; uno de bono
	ld hl,0e285h		;9586   ; el EXTRA encendido?
	ld a,(hl)			;9589
	cp 001h		;958a
	jr nz,zona_hoyo_retiene		;958c
	ld (hl),0ffh		;958e   ; cobrado
	ld a,03ch		;9590   ; un segundo de parpadeo
	ld (0e301h),a		;9592   ; el reloj de la bola de mas
	call bolas_de		;9595   ; una bola mas
	inc (hl)			;9598
	call pinta_bolas		;9599   ; pintada
	ld a,01eh		;959c   ; la musica de la bola
	call suena		;959e
zona_hoyo_retiene:
	ld c,000h		;95a1
	jr retiene		;95a3

; ----------------------------------------------------------------------
; Cinco sitios retienen la bola un segundo y la lanzan. Cada uno, ocho bytes en E313: encendido, columna, alto, velocidad de lado y de alto, sonido y puntos (dos bytes).
; ----------------------------------------------------------------------
zona_embudo_1:		; El paso entre los flippers de la pantalla 1, por arriba
	ld c,008h		;95a5

; ----------------------------------------------------------------------
; 0x95A8, dentro del ld de, es la entrada de la pantalla 2: el mismo paso visto por abajo, con `ld c,10`
; ----------------------------------------------------------------------
	ld de,0100eh		;95a7   ; no carga nada que se use
	call una_vez		;95aa   ; la primera vez
	push bc			;95ad
	call hoyo_cierra		;95ae   ; el hoyo, cerrado
	call levanta_0		;95b1   ; sus dianas, en pie
	pop bc			;95b4
	jr retiene		;95b5
zona_hoyo_izq:		; Pantalla 4: el hoyo de la izquierda
	ld c,018h		;95b7
	jr zona_hoyo_unavez		;95b9
zona_hoyo_der:		; Pantalla 4: el de la derecha
	ld c,020h		;95bb
zona_hoyo_unavez:
	call una_vez		;95bd   ; solo al entrar en la zona
retiene:
	ld b,000h		;95c0
	ld ix,0e313h		;95c2   ; los cinco sitios que retienen
	add ix,bc		;95c6
	ld a,(ix+000h)		;95c8   ; esta encendido?
	and a			;95cb
	ret z			;95cc   ; no: la bola sigue
	ld a,c			;95cd
	ld (0e292h),a		;95ce   ; cual es, para cuando salga
	ld l,(ix+001h)		;95d1   ; la bola, al centro
	ld e,(ix+002h)		;95d4
	call bola_pon		;95d7   ; ahi se queda
	ld l,(ix+003h)		;95da   ; y ya con la velocidad de salida
	ld e,(ix+004h)		;95dd
	call velocidad_pon		;95e0   ; la nueva velocidad
	ld a,03ch		;95e3   ; 60 cuadros quieta
	ld (0ccadh),a		;95e5   ; los cuadros que sigue retenida
	ld a,(ix+005h)		;95e8   ; su sonido
	ld (0e293h),a		;95eb   ; guardado
	ld l,(ix+006h)		;95ee   ; sus puntos
	ld h,(ix+007h)		;95f1
	ld (0e294h),hl		;95f4   ; los puntos de salida
	ret			;95f7
suelta:		; Se acaba la espera: puntos, y sonido de salida
	ld de,(0e294h)		;95f8   ; los puntos de salida
	call suma_puntos		;95fc   ; sumados
	ld a,(0e292h)		;95ff   ; el paso entre pantallas?
	cp 008h		;9602
	jr z,L_960A		;9604   ; el 1?
	cp 010h		;9606
	jr nz,suelta_suena		;9608   ; o el 2?
L_960A:
	call velocidad_lee		;960a   ; hacia abajo no se gasta
	ld a,e			;960d
	and a			;960e
	jp p,suelta_suena		;960f
	call paso_apaga		;9612   ; hacia arriba si: solo salva una vez
suelta_suena:
	ld a,(0e293h)		;9615   ; el sonido
	jp suena		;9618
paso_sube:		; Tres cerezas: el paso entre las pantallas 1 y 2 devuelve la bola hacia arriba
	ld b,002h		;961b
	ld ix,0e31bh		;961d   ; los dos sitios
	ld de,00008h		;9621
paso_sube_pon:
	ld (ix+000h),0ffh		;9624   ; encendido
	ld (ix+004h),08dh		;9628   ; 115 hacia arriba
	ld (ix+005h),001h		;962c
	add ix,de		;9630
	djnz paso_sube_pon		;9632
	ld de,0a2f0h		;9634   ; las flechas
	jr paso_letrero		;9637
paso_baja_2:		; Tres berenjenas: el paso tira la bola hacia abajo
	ld b,002h		;9639
	ld ix,0e31bh		;963b   ; el paso, por arriba
	ld de,00008h		;963f
paso_baja_pon:
	ld (ix+000h),0ffh		;9642
	ld (ix+004h),03fh		;9646   ; 63 hacia abajo
	ld (ix+005h),018h		;964a
	add ix,de		;964e
	djnz paso_baja_pon		;9650
	ld de,0a2f8h		;9652   ; las flechas
paso_letrero:
	ld a,001h		;9655
paso_letrero_pon:		; DE, el letrero; A, el color del hoyo entre los flippers: 1, negro; 0, no se ve
	push af			;9657
	ld hl,0026ah		;9658
	call pinta		;965b   ; pintado
	pop af			;965e
	ld c,01dh		;965f   ; el sprite 29
	jp sprite_color		;9661
paso_apaga:		; El paso, libre
	xor a			;9664
	ld (0e31bh),a		;9665   ; el paso, por arriba
	ld (0e323h),a		;9668   ; los dos
	ld de,0a300h		;966b   ; sin flechas
	jr paso_letrero_pon		;966e
hoyo_izq_sube:		; El hoyo de la izquierda de la pantalla 4 lanza hacia arriba
	ld a,088h		;9670   ; 120 hacia arriba
	ld c,0ffh		;9672
	ld de,0a308h		;9674   ; la flecha de arriba, encendida
	jr hoyo_izq_pon		;9677
hoyo_izq_baja:		; Y lo normal: hacia abajo
	ld a,02ah		;9679   ; 42 hacia abajo
	ld c,001h		;967b
	ld de,0a30eh		;967d   ; la flecha de abajo
hoyo_izq_pon:
	ld (0e32fh),a		;9680   ; la velocidad del hoyo de la izquierda
	ld a,c			;9683
	ld (0e330h),a		;9684   ; y su sonido
	ld hl,007e2h		;9687   ; las dos flechas
	jp pinta		;968a
rel_goma:		; El reloj 12: la goma, hinchada tres cuadros
	and a			;968d
	jr z,rel_goma_quita		;968e
	cp 002h		;9690   ; solo al empezar y al acabar
	ret nz			;9692
	ld de,00038h		;9693   ; los sprites 14 y 15
	ld hl,(0f3cdh)		;9696   ; los atributos de los sprites
	add hl,de			;9699
	ex de,hl			;969a
	ld a,(0e287h)		;969b   ; que goma
	add a,a			;969e   ; ocho bytes por goma
	add a,a			;969f   ; por ocho
	add a,a			;96a0
	ld c,a			;96a1
	ld b,000h		;96a2
	ld hl,0a314h		;96a4
	add hl,bc			;96a7   ; los dos sprites de esa goma
	ld c,008h		;96a8
	call 0005ch		;96aa   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld a,001h		;96ad   ; el golpe
	jp suena_segun		;96af
rel_goma_quita:
	ld de,00038h		;96b2
	ld hl,(0f3cdh)		;96b5   ; los atributos de los sprites
	add hl,de			;96b8
	ld a,0d1h		;96b9   ; 209: fuera de la vista
	call 0004dh		;96bb   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;96be
	inc hl			;96bf
	inc hl			;96c0
	inc hl			;96c1   ; y el otro
	ld a,0d1h		;96c2
	jp 0004dh		;96c4   ; BIOS WRTVRM - Writes data in VRAM
diana:		; Se cae una diana del grupo C
	push de			;96c7   ; HL, el mapa; se usa al final
	ld b,000h		;96c8
	ld hl,0e28dh		;96ca   ; cuantas le quedan
	add hl,bc			;96cd
	dec (hl)			;96ce   ; uno menos
	ex af,af'			;96cf
	dec c			;96d0   ; el grupo 0?
	jp p,diana_letra		;96d1
	ex af,af'			;96d4
	jr nz,diana_suena		;96d5   ; le quedan
	call hoyo_abre		;96d7   ; las dos: se abre el hoyo de la derecha
	call bono		;96da   ; uno de bono
	jr diana_suena		;96dd   ; y los puntos
diana_letra:
	ld a,c			;96df
	cp 003h		;96e0   ; el grupo 4?
	jr z,diana_grupo_4		;96e2
	cp 001h		;96e4   ; la letra de su grupo: 1, 2 o 4
	rla			;96e6
	ld hl,0e282h		;96e7   ; las letras encendidas
	and (hl)			;96ea   ; encendida?
	call nz,bono		;96eb   ; uno de bono por cada diana
	jr diana_suena		;96ee
diana_grupo_4:
	ex af,af'			;96f0
	jr nz,diana_suena		;96f1   ; quedan
	call hoyo_izq_sube		;96f3   ; las cuatro: el hoyo de la izquierda lanza hacia arriba
	call bono		;96f6   ; uno de bono
	ld a,011h		;96f9   ; su musica
	call suena		;96fb
	jr diana_puntos		;96fe
diana_suena:
	ld a,003h		;9700   ; una diana
	call suena_segun		;9702
diana_puntos:
	ld de,00030h		;9705   ; 300 puntos
	call suma_puntos		;9708   ; al marcador
	ld de,0a354h		;970b   ; y se borra
	pop hl			;970e
	jp pinta_mapa		;970f
levanta_0:		; Las dos dianas del saliente de la pantalla 1
	ld hl,0a35ah		;9712
	ld de,0e28dh		;9715   ; las dianas en pie: grupo 0
	jr levanta		;9718
levanta_a:		; Las tres de la A
	ld hl,0a361h		;971a
	ld de,0e28eh		;971d   ; las dianas de la A
	jr levanta		;9720
levanta_b:
	ld hl,0a368h		;9722
	ld de,0e28fh		;9725   ; las de la B
	jr levanta		;9728
levanta_c:
	ld hl,0a36fh		;972a
	ld de,0e290h		;972d   ; las de la C
	jr levanta		;9730
levanta_todas:
	call levanta_0		;9732   ; las de arriba
	call levanta_a		;9735   ; y las de las letras
	call levanta_b		;9738
	call levanta_c		;973b
levanta_4:		; Las cuatro de la pantalla 4
	ld hl,0a376h		;973e
	ld de,0e291h		;9741   ; las cuatro de abajo
levanta:		; HL: casilla, cuantas, cada cuantas casillas, donde y el dibujo. DE, su cuenta
	ld a,(hl)			;9744   ; el dibujo de la diana
	ex af,af'			;9745
	inc hl			;9746
	ld a,(hl)			;9747
	ld (de),a			;9748   ; las que quedan en pie
	inc hl			;9749
	ld c,(hl)			;974a   ; 1, en fila; 32, en columna
	ld b,000h		;974b
	inc hl			;974d   ; despues, la direccion
	ld e,(hl)			;974e   ; el primer sitio
	inc hl			;974f
	ld d,(hl)			;9750
	inc hl			;9751
	ex de,hl			;9752   ; el mapa de choques
	push hl			;9753
levanta_una:
	ex af,af'			;9754
	ld (hl),a			;9755   ; vuelve a chocar
	add hl,bc			;9756   ; la siguiente
	ex af,af'			;9757
	dec a			;9758
	jr nz,levanta_una		;9759   ; todas
	ex de,hl			;975b   ; el dibujo
	ld e,(hl)			;975c   ; el puntero al dibujo
	inc hl			;975d
	ld d,(hl)			;975e   ; la direccion
	pop hl			;975f
	jp pinta_mapa		;9760
zona_canal:		; Pantalla 4: la bola sube por el canal de la izquierda
	call una_vez		;9763   ; solo al entrar en la zona
	call velocidad_lee		;9766   ; hacia arriba?
	ld a,e			;9769
	and a			;976a
	ret p			;976b
	cp 0c1h		;976c   ; y a mas de 63: solo la lanzada
	ret nc			;976e
	call levanta_4		;976f   ; las cuatro dianas, en pie
	xor a			;9772
	ld (0e283h),a		;9773   ; calla el aviso
	call hoyo_izq_baja		;9776   ; el hoyo vuelve a lanzar hacia abajo
	ld a,016h		;9779
	jr zona_suena		;977b
zona_curva:		; Pantalla 2: el paso de abajo a la izquierda
	call una_vez		;977d   ; solo al entrar en la zona
	call velocidad_lee		;9780   ; la velocidad
	ld a,e			;9783
	and a			;9784
	ret m			;9785   ; subiendo, nada
	ld a,017h		;9786   ; bajando, suena
zona_suena:
	jp suena		;9788
zona_aviso:		; Pantalla 4: debajo del hoyo de la izquierda empieza un aviso, que no para hasta que la bola sube por el canal o se pierde
	ld a,0ffh		;978b
	ld (0e283h),a		;978d   ; el aviso
	ret			;9790
valor_hoyo:		; Lo que vale el hoyo de la derecha: 1, 2, 3, 5, 10, 20, 30 o 50 mil
	ld c,a			;9791
	ld b,000h		;9792
	ld hl,0a392h		;9794
	add hl,bc			;9797   ; la tabla
	ld a,(hl)			;9798
	ld (0e31ah),a		;9799   ; los puntos que dara
	ld de,00189h		;979c   ; en el marcador de la mesa
	jp pinta_dos_cifras		;979f
puerta_abre:		; La puerta de arriba a la derecha
	ld a,0ffh		;97a2   ; reloj 13, sin fin: mira en cada cuadro si la bola ha pasado
	ld (0e2f9h),a		;97a4   ; el reloj de la puerta
	ld a,048h		;97a7   ; el sprite 4, abierta
	ld c,004h		;97a9
	call sprite_dibujo		;97ab
	scf			;97ae   ; acarreo: no hay rebote
	ret			;97af
rel_puerta:		; Se cierra cuando la bola se aparta
	exx			;97b0
	call bola_lee		;97b1   ; donde esta
	ld a,l			;97b4
	cp 087h		;97b5   ; entre las columnas 135 y 150 sigue abierta
	jr c,rel_puerta_cierra		;97b7
	cp 097h		;97b9
	ret c			;97bb
rel_puerta_cierra:
	exx			;97bc
	xor a			;97bd
	ld (de),a			;97be   ; reloj parado
	ld a,026h		;97bf   ; otra vez choca
	ld (0d688h),a		;97c1
	ld a,044h		;97c4   ; cerrada
	ld c,004h		;97c6
	jp sprite_dibujo		;97c8
desvio_abre:		; La puerta del pasillo de la derecha de la pantalla 4: la bola vuelve al flipper
	ld a,050h		;97cb
	ld (0e286h),a		;97cd   ; abierta; 50 es tambien su dibujo
	ld b,000h		;97d0   ; lo que se pone en el mapa de choques
	ld c,0f0h		;97d2
	ld d,0f1h		;97d4
	ld e,0ffh		;97d6
	jr desvio_pon		;97d8   ; y a pintarla
zona_desvio:		; La bola ha pasado: se cierra
	call una_vez		;97da   ; solo al entrar en la zona
	ld a,(0e286h)		;97dd   ; paso por la C con la puerta abierta?
	and a			;97e0
	ret p			;97e1
desvio_cierra:
	xor a			;97e2
	ld (0e286h),a		;97e3   ; el desvio: 0, cerrado
	ld c,a			;97e6
	ld a,04ch		;97e7   ; el dibujo de cerrada
	ld b,02fh		;97e9
	ld d,085h		;97eb
	ld e,c			;97ed
desvio_pon:
	ld ix,0e009h		;97ee   ; dos casillas y las dos de debajo
	ld (ix+000h),b		;97f2
	ld (ix+001h),c		;97f5   ; a su derecha
	ld (ix+020h),d		;97f8   ; debajo
	ld (ix+021h),e		;97fb   ; y debajo a la derecha
	ld c,005h		;97fe   ; el sprite 5
	jp sprite_dibujo		;9800
hoyo_abre:		; El hoyo de la derecha de la pantalla 1
	ld hl,0d729h		;9803
	ld (hl),000h		;9806   ; ya no choca
	ld de,0a354h		;9808
	jr hoyo_pinta		;980b   ; y a pintarlo
hoyo_cierra:
	ld hl,0d729h		;980d
	ld (hl),0aah		;9810   ; una pared
	ld de,0a357h		;9812
hoyo_pinta:
	jp pinta_mapa		;9815

; ----------------------------------------------------------------------
; ===== LAS FRUTAS =====
; ----------------------------------------------------------------------
gira_fruta:		; La diana de la ventana A (0-2) pone a girar su fruta
	ld hl,0e2fdh		;9818   ; la espera entre premios
	inc (hl)			;981b   ; todavia se cobra el premio anterior?
	dec (hl)			;981c
	ret nz			;981d
	push af			;981e   ; la ventana, a salvo
	call borde_fruta		;981f   ; el borde de la pantalla, del color de la diana
	pop af			;9822
	ld e,a			;9823
	ld d,000h		;9824
	ld hl,0e2fah		;9826   ; los relojes de las frutas
	add hl,de			;9829   ; E2FA mas la ventana
	ld (hl),001h		;982a   ; su reloj
	ex de,hl			;982c
	add hl,hl			;982d   ; ocho bytes por ventana
	add hl,hl			;982e
	add hl,hl			;982f
	ld de,0e33ch		;9830   ; las frutas que faltan
	add hl,de			;9833
	call azar		;9834   ; entre 6 y 13 frutas
	rra			;9837
	and 007h		;9838   ; de 0 a 7
	add a,006h		;983a
	ld (hl),a			;983c
	ld de,00030h		;983d   ; 300 puntos
	call suma_puntos		;9840   ; al marcador
	ld a,01ch		;9843   ; el sonido de girar
	jp suena		;9845
rel_fruta_1:		; Los relojes 14, 15 y 16
	ld ix,0e33bh		;9848   ; la fruta 1
	ld iy,0e353h		;984c   ; la ventana 1
	jr rel_fruta		;9850
rel_fruta_2:
	ld ix,0e343h		;9852   ; la fruta 2
	ld iy,0e35bh		;9856   ; la ventana 2
	jr rel_fruta		;985a
rel_fruta_3:
	ld ix,0e34bh		;985c   ; la fruta 3
	ld iy,0e363h		;9860   ; la ventana 3
rel_fruta:
	and a			;9864
	ret nz			;9865
	ld a,(ix+000h)		;9866   ; a media fruta?
	and a			;9869
	jr nz,rel_fruta_media		;986a
	dec (ix+001h)		;986c   ; una fruta menos
	jr z,rel_fruta_para		;986f   ; era la ultima
	ld a,(ix+002h)		;9871   ; la siguiente, de cuatro
	inc a			;9874
	and 003h		;9875   ; vuelta a la primera
	ld (ix+002h),a		;9877
	add a,(ix+004h)		;987a   ; la tira de esa ventana
	ld l,a			;987d
	ld a,(ix+005h)		;987e
	adc a,000h		;9881
	ld h,a			;9883   ; su direccion
	ld a,(hl)			;9884   ; que fruta es
	ld (ix+003h),a		;9885
rel_fruta_media:
	ld a,003h		;9888   ; otra media dentro de tres cuadros
	ld (de),a			;988a
	ld a,(iy+005h)		;988b   ; lo de arriba pasa abajo
	ld (iy+001h),a		;988e
	ld a,(iy+006h)		;9891
	ld (iy+002h),a		;9894
	ld a,(ix+003h)		;9897   ; cada fruta, dos mitades de dos casillas
	add a,a			;989a   ; dos por fruta
	add a,(ix+000h)		;989b
	add a,a			;989e   ; y dos casillas por mitad
	ld e,a			;989f
	ld d,000h		;98a0
	ld hl,0a412h		;98a2   ; las casillas de esa mitad
	add hl,de			;98a5
	ld a,(hl)			;98a6   ; la primera casilla
	ld (iy+005h),a		;98a7
	inc hl			;98aa
	ld a,(hl)			;98ab   ; la segunda
	ld (iy+006h),a		;98ac
	ld a,(ix+000h)		;98af
	xor 001h		;98b2   ; la otra mitad
	ld (ix+000h),a		;98b4
	ld l,(ix+006h)		;98b7   ; en su ventana
	ld h,(ix+007h)		;98ba
	push iy		;98bd   ; la ventana entera
	pop de			;98bf
	jp pinta		;98c0
rel_fruta_para:
	xor a			;98c3
	ld b,003h		;98c4   ; se han parado las tres?
	ld hl,0e2fah		;98c6   ; los tres relojes
rel_fruta_parada:
	or (hl)			;98c9
	inc hl			;98ca
	djnz rel_fruta_parada		;98cb
	jr nz,rel_fruta_suena		;98cd   ; no
	ld iy,0e33bh		;98cf   ; la primera
	ld a,(iy+003h)		;98d3
	cp (iy+00bh)		;98d6   ; igual que la segunda?
	jr nz,rel_fruta_suena		;98d9
	cp (iy+013h)		;98db   ; y que la tercera?
	jr z,frutas_iguales		;98de
rel_fruta_suena:
	ld e,(ix+003h)		;98e0
	ld d,000h		;98e3
	ld hl,0a421h		;98e5   ; cada fruta, su sonido
	add hl,de			;98e8
	ld a,(hl)			;98e9
	jr frutas_suena		;98ea
frutas_iguales:
	ld hl,0e2fdh		;98ec   ; la espera entre premios
	ld (hl),078h		;98ef   ; dos segundos sin volver a girar
	cp 001h		;98f1   ; 1, cerezas
	jr z,frutas_cereza		;98f3
	cp 002h		;98f5   ; 2, berenjenas
	jr z,frutas_berenjena		;98f7
	ld de,01000h		;98f9   ; 0, campanas: 10.000 puntos
	call suma_puntos		;98fc   ; al marcador
	call multiplicador		;98ff   ; el multiplicador sube
	ld a,(0e31fh)		;9902   ; el paso, hacia arriba?
	and a			;9905
	jp m,frutas_campana		;9906
	call paso_apaga		;9909   ; si no, libre
frutas_campana:
	ld a,005h		;990c
	jr frutas_suena		;990e
frutas_cereza:
	ld de,00500h		;9910   ; 5.000 puntos
	call suma_puntos		;9913   ; al marcador
	call bono		;9916   ; uno de bono
	call paso_sube		;9919   ; el paso salva la bola
	call hoyo_izq_sube		;991c   ; y el hoyo de la izquierda, tambien hacia arriba
	ld a,009h		;991f
	jr frutas_suena		;9921
frutas_berenjena:
	call paso_baja_2		;9923   ; lo malo: el paso tira la bola
	call hoyo_izq_baja		;9926   ; y el hoyo, hacia abajo
	ld a,019h		;9929
frutas_suena:
	jp suena		;992b
rel_nada:
	ret			;992e

; ----------------------------------------------------------------------
; ===== EL BORDE DE LA PANTALLA =====
; ----------------------------------------------------------------------
borde_fruta:		; El borde, del color de la diana A: verde, rojo o amarillo
	ld e,a			;992f
	ld d,000h		;9930   ; de indice
	ld hl,0a41eh		;9932   ; los tres colores
	add hl,de			;9935
	ld b,(hl)			;9936
borde_color:		; B, siete cuadros
	ld hl,0e2feh		;9937   ; el reloj del borde
	ld (hl),007h		;993a
	jr borde_pon		;993c
rel_borde:		; El reloj 18: otra vez negro
	and a			;993e
	ret nz			;993f
borde_negro:
	ld b,001h		;9940
borde_pon:
	ld c,007h		;9942   ; registro 7
	jp 00047h		;9944   ; BIOS WRTVDP - Writes data in the VDP-register
diana_300:		; La verde de la derecha de la pantalla 1
	ld b,003h		;9947   ; el borde, en verde
	call borde_color		;9949
	ld de,00030h		;994c   ; 300 puntos
	call suma_puntos		;994f   ; al marcador
	call bono		;9952   ; uno de bono
	ld a,004h		;9955
	jp suena_segun		;9957   ; el sonido de los premios
diana_1000:		; Paga lo que pone en la mesa, de 1.000 a 10.000, y sube 1.000
	ld a,(0e28ah)		;995a   ; cuantos miles
	push af			;995d
	ld d,a			;995e
	ld e,000h		;995f
	call suma_puntos		;9961   ; al marcador
	ld b,003h		;9964   ; el borde, en verde
	call borde_color		;9966
	ld a,004h		;9969   ; el sonido de los premios
	call suena_segun		;996b
	pop af			;996e
	cp 010h		;996f   ; diez: ya no sube
	ret z			;9971
	add a,001h		;9972
	daa			;9974   ; uno mas, en decimal
	ld (0e28ah),a		;9975   ; los miles de la diana que sube
	ld de,006a7h		;9978   ; pintado en la mesa
	jp pinta_dos_cifras		;997b
rel_bola_mas:		; El reloj 21: el borde parpadea al ganar una bola
	and a			;997e
	jr z,rel_bola_mas_fin		;997f
	ld c,a			;9981
	and 003h		;9982   ; cada cuatro cuadros
	ret nz			;9984
	ld a,c			;9985
	and 004h		;9986   ; blanco
	ld b,00fh		;9988   ; el blanco
	jr z,rel_bola_mas_pon		;998a
	ld b,001h		;998c   ; o negro
rel_bola_mas_pon:
	ld c,007h		;998e
	jp 00047h		;9990   ; BIOS WRTVDP - Writes data in the VDP-register
rel_bola_mas_fin:
	ld de,0a39ah		;9993   ; otra vez "SCORE"
	ld hl,00168h		;9996
	jp pinta		;9999

; ----------------------------------------------------------------------
; ===== LA PAUSA Y LA TRAMPA =====
; ----------------------------------------------------------------------
pausa_y_copia:		; Si el programa se ha copiado a RAM y lo han arreglado para que ande, la partida se vuelve demostracion
	ld de,0e26eh		;999c   ; 0, partida; FF, demostracion
	ld a,(de)			;999f   ; ya es demostracion
	and a			;99a0
	ret nz			;99a1
	ld hl,(0e271h)		;99a2   ; 07C0, puesto en 9EA6
	ld bc,l9df4h		;99a5   ; suman A5B4, sin que se vea la direccion
	add hl,bc			;99a8
	ld a,(hl)			;99a9   ; cuatro bytes de la lista de 0xA587
	inc hl			;99aa
	inc hl			;99ab
	add a,(hl)			;99ac   ; el primero y el tercero
	ld bc,0002bh		;99ad
	add hl,bc			;99b0   ; 45 bytes mas alla
	add a,(hl)			;99b1
	inc hl			;99b2
	inc hl			;99b3
	add a,(hl)			;99b4   ; y el otro par
	cp 04ch		;99b5   ; suman 4C?
	jr z,pausa		;99b7   ; en su sitio
	xor a			;99b9   ; no: los han tocado
	dec a			;99ba
	ld (de),a			;99bb   ; FF: se queda sin mandos
pausa:
	call tecla_stop		;99bc   ; STOP
	jr nz,pausa_sigue		;99bf
	xor a			;99c1
	call suena		;99c2   ; calla
	ld b,03ch		;99c5   ; un segundo por lo menos
	call espera_b		;99c7
pausa_espera:
	call tecla_stop		;99ca   ; hasta que se vuelve a pulsar
	jr nz,pausa_espera		;99cd
pausa_sigue:
	ld a,(0e283h)		;99cf   ; el aviso, encendido?
	and a			;99d2
	ret z			;99d3
	ld a,00fh		;99d4   ; se pide en cada cuadro: suena seguido
	jp suena		;99d6
pantalla_titulo:		; Los dibujos del titulo
	call borde_negro		;99d9
	call 00041h		;99dc   ; BIOS DISSCR - Inhibits the screen display | a oscuras
	xor a			;99df
	ld (0cc8bh),a		;99e0   ; la primera pantalla
	ld (0e26bh),a		;99e3   ; la fila que hay arriba en la pantalla
	call suena		;99e6   ; calla
	call esconde_sprites		;99e9   ; sprites, fuera
	call pantalla_datos		;99ec
	ld e,0cch		;99ef   ; la bola, tambien
	call bola_pon		;99f1   ; ahi se queda
	ld de,0b9b3h		;99f4   ; las letras que no usa la mesa
titulo_letras:
	call carga_letras		;99f7
	jr nz,titulo_letras		;99fa
	ld a,0ffh		;99fc   ; FE y FF tambien van repetidos
	ld de,0ba17h		;99fe   ; el rotulo
	ld bc,00100h		;9a01   ; desde la casilla 20
	ld hl,(0f3cbh)		;9a04   ; la de dibujos
	add hl,bc			;9a07   ; por debajo quedan las letras
	ld bc,0021ch		;9a08   ; 540 bytes
	push bc			;9a0b   ; los datos, a salvo
	push de			;9a0c   ; para la segunda vez
	push hl			;9a0d
	call descomprime_0		;9a0e
	pop hl			;9a11
	ld de,00800h		;9a12
	add hl,de			;9a15   ; en los dos primeros tercios
	pop de			;9a16
	pop bc			;9a17
	ex af,af'			;9a18   ; otra vez FF
	call descomprime_0		;9a19
titulo_limpio:		; El titulo, sin los creditos ni el menu
	ld b,003h		;9a1c   ; los tres tercios
	ld hl,(0f3c9h)		;9a1e   ; la tabla de colores
titulo_tercio:
	push bc			;9a21
	ld a,0e0h		;9a22   ; las letras, grises
	ld bc,00100h		;9a24
	call rellena		;9a27
	ld a,090h		;9a2a   ; el rotulo, rojo
	ld bc,00210h		;9a2c   ; 66 casillas
	call rellena		;9a2f
	ld c,00eh		;9a32
	ld de,0a437h		;9a34   ; las catorce ultimas, a rayas
	call ocho_veces		;9a37
	ld bc,00480h		;9a3a   ; al tercio siguiente
	add hl,bc			;9a3d
	pop bc			;9a3e
	djnz titulo_tercio		;9a3f
	ld a,b			;9a41   ; 0, la casilla vacia
	ld bc,00300h		;9a42   ; la pantalla, en blanco
	ld hl,(0f3c7h)		;9a45   ; la tabla de nombres
	call 00056h		;9a48   ; BIOS FILVRM - Fills VRAM with value
	ld de,0bc33h		;9a4b   ; ROLLER BALL
	ld hl,00005h		;9a4e
	call pinta		;9a51   ; fila 0, columna 5
	ld de,0bcefh		;9a54   ; y HAL LABORATORY
	ld hl,002e6h		;9a57
	call pinta		;9a5a   ; fila 23
	jp 00044h		;9a5d   ; BIOS ENASCR - Displays the screen | se ve

; ----------------------------------------------------------------------
; ===== LA PANTALLA =====
; ----------------------------------------------------------------------
carga_letras:		; Dibujos sueltos: [por donde] y ocho bytes, hasta un 0. En los tres tercios
	ld ix,(0f3cbh)		;9a60   ; la de dibujos
carga_en:		; Lo mismo desde IX. Z si se ha acabado
	ld a,(de)			;9a64
	and a			;9a65   ; el final
	ret z			;9a66   ; no hay mas dibujos
	ld c,a			;9a67   ; desplazamiento
	inc de			;9a68
	push de			;9a69
	ld b,000h		;9a6a
	push ix		;9a6c   ; la tabla
	pop hl			;9a6e
	add hl,bc			;9a6f
	ld c,003h		;9a70   ; tres tercios
carga_tercio:
	pop de			;9a72
	push de			;9a73
	ld b,008h		;9a74
carga_byte:
	ld a,(de)			;9a76
	inc de			;9a77
	call 0004dh		;9a78   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;9a7b
	djnz carga_byte		;9a7c
	ld a,c			;9a7e
	ld bc,007f8h		;9a7f   ; al tercio siguiente
	add hl,bc			;9a82
	ld c,a			;9a83
	dec c			;9a84   ; uno menos
	jr nz,carga_tercio		;9a85
	pop hl			;9a87
	inc c			;9a88   ; no era el final
	ret			;9a89
descomprime_0:		; BC bytes de ROM desde DE, a la VRAM: un 0 lleva detras cuantos son
	ex af,af'			;9a8a
descomprime:		; Y con A' a FF, tambien los FE y los FF
	push bc			;9a8b
	ld a,(de)			;9a8c
	inc de			;9a8d   ; C, el byte
	ld c,a			;9a8e
	and a			;9a8f   ; un cero?
	jr z,descomprime_varios		;9a90
	cp 0feh		;9a92   ; FE o FF?
	jr c,descomprime_uno		;9a94
	ex af,af'			;9a96   ; se repiten?
	ld b,a			;9a97
	ex af,af'			;9a98
	inc b			;9a99   ; con FF da cero
	jr nz,descomprime_uno		;9a9a
descomprime_varios:
	ld a,(de)			;9a9c   ; cuantos
	inc de			;9a9d
	ex (sp),hl			;9a9e   ; un byte mas gastado
	dec hl			;9a9f
	ex (sp),hl			;9aa0
	jr descomprime_escribe		;9aa1
descomprime_uno:
	ld a,001h		;9aa3
descomprime_escribe:
	ld b,a			;9aa5
	ld a,c			;9aa6
descomprime_byte:
	call 0004dh		;9aa7   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;9aaa
	djnz descomprime_byte		;9aab
	pop bc			;9aad   ; lo que queda
	dec bc			;9aae
	ld a,c			;9aaf
	or b			;9ab0
	jr nz,descomprime		;9ab1   ; hasta que se acaba la ROM
	ret			;9ab3
ocho_veces:		; Los ocho bytes de DE, C veces
	push de			;9ab4
	ld b,008h		;9ab5
ocho_byte:
	ld a,(de)			;9ab7
	inc de			;9ab8
	call 0004dh		;9ab9   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;9abc
	djnz ocho_byte		;9abd
	pop de			;9abf   ; las veces que diga C
	dec c			;9ac0
	jr nz,ocho_veces		;9ac1
	ret			;9ac3
rellena:		; BC bytes a A, y HL detras
	push bc			;9ac4
	push hl			;9ac5
	call 00056h		;9ac6   ; BIOS FILVRM - Fills VRAM with value
	pop hl			;9ac9
	pop bc			;9aca
	add hl,bc			;9acb   ; por donde sigue
	ret			;9acc

; ----------------------------------------------------------------------
; ===== SONAR, ESPERAR Y MANDOS =====
; ----------------------------------------------------------------------
suena_segun:		; Cada ruido tiene dos sonidos: uno para las dos pantallas de arriba y otro para las de abajo
	add a,a			;9acd
	ld e,a			;9ace   ; dos sonidos por ruido
	ld d,000h		;9acf
	ld a,(0cc8bh)		;9ad1   ; en que mitad
	cp 002h		;9ad4
	jr c,suena_segun_elige		;9ad6
	inc e			;9ad8   ; el segundo
suena_segun_elige:
	ld hl,0a424h		;9ad9
	add hl,de			;9adc   ; en la tabla
	ld a,(hl)			;9add
	jp suena		;9ade
espera_b:		; B cuadros
	call espera		;9ae1   ; un cuadro
	djnz espera_b		;9ae4
	ret			;9ae6
cuadro_relojes:		; Los relojes, un cuadro y la bola
	call relojes		;9ae7   ; los relojes
cuadro_bola:		; Espera un cuadro y pone los dos sprites de la bola
	push bc			;9aea
	push de			;9aeb
	call espera		;9aec   ; un cuadro
	call bola_lee		;9aef   ; la bola es su centro
	ld a,e			;9af2
	sub 005h		;9af3   ; el sprite, cinco puntos mas arriba
	ld e,a			;9af5
	ld a,l			;9af6
	sub 004h		;9af7   ; y cuatro a la izquierda
	ld d,a			;9af9
	ld c,010h		;9afa   ; el gris
	call sprite_sitio		;9afc   ; su sitio
	inc c			;9aff   ; y el brillo
	call sprite_sitio		;9b00
	pop de			;9b03
	pop bc			;9b04
	ret			;9b05
espera:
	ld hl,0e26dh		;9b06   ; el aviso de la interrupcion
espera_aviso:
	ld a,(hl)			;9b09   ; hasta la interrupcion
	and a			;9b0a   ; todavia no
	jr z,espera_aviso		;9b0b
	ld (hl),000h		;9b0d   ; otra
	ret			;9b0f
interrupcion:		; El gancho H.TIMI: avisa y toca
	ld hl,0e26dh		;9b10   ; el aviso de la interrupcion
	ld (hl),001h		;9b13
	jp toca		;9b15
mando:		; El mando C (0, izquierdo; 1, derecho). Z si esta pulsado
	push bc			;9b18
	ld a,(0e26eh)		;9b19   ; 0, partida; FF, demostracion
	and a			;9b1c   ; la demostracion?
	jr z,mando_teclado		;9b1d
	ld b,000h		;9b1f
	ld hl,0e275h		;9b21   ; cuando toca cambiar
	add hl,bc			;9b24
	dec (hl)			;9b25   ; todavia no
	jr nz,mando_demo_lee		;9b26
	call azar		;9b28   ; entre 32 y 63 pasos
	and 01fh		;9b2b
	add a,020h		;9b2d
	ld (hl),a			;9b2f   ; para la proxima
	inc hl			;9b30
	inc hl			;9b31
	push hl			;9b32
	call bola_lee		;9b33   ; donde esta la bola
	pop hl			;9b36
	ld a,e			;9b37
	cp 088h		;9b38   ; por encima de 136, sueltos
	jr c,mando_demo		;9b3a
	call azar		;9b3c   ; por debajo, a cara o cruz
	and 002h		;9b3f   ; 0 o 2
mando_demo:
	ld (hl),a			;9b41
	dec hl			;9b42
	dec hl			;9b43
mando_demo_lee:
	inc hl			;9b44
	inc hl			;9b45
	ld a,(hl)			;9b46   ; 0, pulsado
	and a			;9b47
	pop bc			;9b48
	ret			;9b49
mando_teclado:
	ld a,(0e27fh)		;9b4a   ; con que se empezo
	and a			;9b4d
	jr nz,mando_joystick		;9b4e   ; con un joystick
	ld a,007h		;9b50   ; la fila 7
	call 00141h		;9b52   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;9b55   ; 1, pulsada
	pop bc			;9b56   ; C, que mando
	inc c			;9b57
	dec c			;9b58
	jr nz,mando_derecho		;9b59
	and 00ch		;9b5b   ; izquierdo: ESC y TAB
	jr mando_responde		;9b5d   ; dos teclas
mando_derecho:
	and 0e0h		;9b5f   ; derecho: BS, SELECT y RETURN
mando_responde:
	jr z,mando_suelto		;9b61
	xor a			;9b63
	ret			;9b64
mando_suelto:
	inc a			;9b65
	ret			;9b66
mando_joystick:
	add a,c			;9b67   ; el boton 1 es el izquierdo, y el 2 el derecho
	add a,c			;9b68
	call 000d8h		;9b69   ; BIOS GTTRIG - Returns current trigger status
	pop bc			;9b6c
	inc a			;9b6d   ; 0, pulsado
	ret			;9b6e
tecla_stop:		; Z si se acaba de pulsar STOP
	ld a,007h		;9b6f
	call 00141h		;9b71   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | la fila 7
	and 010h		;9b74   ; STOP
	ld hl,0e27ch		;9b76   ; la tecla STOP, antes
	inc (hl)			;9b79   ; estaba suelta?
	dec (hl)			;9b7a
	ld (hl),a			;9b7b
	jr nz,tecla_stop_ya		;9b7c   ; estaba suelta: vale lo de ahora
	inc a			;9b7e   ; seguia pulsada: no cuenta
tecla_stop_ya:
	and a			;9b7f
	ret			;9b80
mando_direccion:		; A, hacia donde se acaba de mover el mando; 0 si ya estaba asi
	ld a,(0e27fh)		;9b81   ; con que se juega: 0, teclado; 1 y 2, joysticks
	call 000d5h		;9b84   ; BIOS GTSTCK - Returns the joystick status
	ld hl,0e27bh		;9b87   ; de la vez anterior
	inc (hl)			;9b8a   ; estaba quieto?
	dec (hl)			;9b8b
	ld (hl),a			;9b8c
	ret z			;9b8d
	xor a			;9b8e   ; no: no cuenta
	ret			;9b8f
botones:		; A, el que se acaba de pulsar: 0, espacio; 1 y 2, los joysticks. Negativo, ninguno
	ld b,002h		;9b90   ; los tres
botones_otro:
	push bc			;9b92
	ld a,b			;9b93   ; A, el que sea
	call 000d8h		;9b94   ; BIOS GTTRIG - Returns current trigger status
	pop bc			;9b97
	and a			;9b98
	jr nz,botones_ya		;9b99
	dec b			;9b9b   ; otro
	jp p,botones_otro		;9b9c
botones_ya:
	ld a,b			;9b9f
	ld hl,0e27dh		;9ba0   ; el de antes
	inc (hl)			;9ba3   ; ya habia uno?
	ld (hl),a			;9ba4
	jr nz,botones_nada		;9ba5
	and a			;9ba7
	ret m			;9ba8   ; ninguno
	ld (0e27fh),a		;9ba9   ; con este se juega
	ret			;9bac
botones_nada:
	xor a			;9bad
	dec a			;9bae
	ret			;9baf

; ----------------------------------------------------------------------
; ===== PINTAR EN LA MESA =====
; ----------------------------------------------------------------------
pinta_mapa:		; Como `pinta`, con HL en el mapa de choques
	ld bc,029a9h		;9bb0   ; del mapa de choques a la posicion en la mesa
	add hl,bc			;9bb3   ; en la mesa
pinta:		; DE, un letrero: [cuantas] casillas [salto] [cuantas]... 0. HL, su posicion en la mesa. Lo escribe en ella y, si se ve, en la VRAM
	push hl			;9bb4
	ld bc,0e3abh		;9bb5   ; la mesa
	add hl,bc			;9bb8
	ld a,(00007h)		;9bb9   ; el puerto del VDP
	ld c,a			;9bbc   ; C, el puerto
	ex de,hl			;9bbd
	xor a			;9bbe
	ld b,a			;9bbf
	exx			;9bc0
	ld hl,(0e26bh)		;9bc1   ; la fila que hay arriba
	ld h,a			;9bc4
	ld b,a			;9bc5   ; 32 bytes por fila
	add hl,hl			;9bc6   ; por 32
	add hl,hl			;9bc7   ; por 32
	add hl,hl			;9bc8
	add hl,hl			;9bc9
	add hl,hl			;9bca
	ex de,hl			;9bcb
	pop hl			;9bcc   ; la posicion
	sbc hl,de		;9bcd   ; desde lo alto de la pantalla
	ex de,hl			;9bcf
pinta_trozo:
	jp m,pinta_no_se_ve		;9bd0   ; por encima
	ld a,e			;9bd3
	sub 000h		;9bd4   ; mas abajo de la fila 23?
	ld a,d			;9bd6   ; 768 casillas
	sbc a,003h		;9bd7
	jr nc,pinta_no_se_ve		;9bd9
	ld hl,(0f3c7h)		;9bdb   ; la tabla de nombres
	add hl,de			;9bde
	call 00053h		;9bdf   ; BIOS SETWRT - Enables VDP to write | se ve
	exx			;9be2
	ld a,(hl)			;9be3   ; cuantas
	ld b,a			;9be4   ; B, cuantas
	inc hl			;9be5
	exx			;9be6
	ld c,a			;9be7   ; y tambien en C, para el salto
	exx			;9be8
pinta_casilla:
	ld a,(hl)			;9be9
	inc hl			;9bea
	ld (de),a			;9beb   ; en la mesa
	inc de			;9bec
	out (c),a		;9bed   ; y en la pantalla
	djnz pinta_casilla		;9bef
pinta_salto:
	ld a,(hl)			;9bf1   ; el salto
	and a			;9bf2
	ret z			;9bf3   ; el final
	add a,e			;9bf4   ; lo que salta
	ld e,a			;9bf5
	ld a,b			;9bf6   ; con acarreo
	adc a,d			;9bf7
	ld d,a			;9bf8
	ld a,(hl)			;9bf9
	inc hl			;9bfa
	exx			;9bfb   ; en las dos
	ex de,hl			;9bfc
	add hl,bc			;9bfd   ; y en la pantalla
	ld c,a			;9bfe
	adc hl,bc		;9bff   ; HL, la VRAM: mas las pintadas y el salto
	ex de,hl			;9c01
	jr pinta_trozo		;9c02
pinta_no_se_ve:
	exx			;9c04
	ld a,(hl)			;9c05   ; cuantas
	exx			;9c06
	ld c,a			;9c07
	exx			;9c08
	ld a,c			;9c09   ; cuantas
	ld c,(hl)			;9c0a
	inc hl			;9c0b
	ldir		;9c0c   ; solo en la mesa
	ld c,a			;9c0e
	jr pinta_salto		;9c0f

; ----------------------------------------------------------------------
; ===== LOS PUNTOS =====
; ----------------------------------------------------------------------
azar:		; A: el registro R sumado a lo que habia
	push hl			;9c11
	ld hl,0e288h		;9c12   ; el azar
	ld a,r		;9c15   ; lo que mueve el azar
	adc a,(hl)			;9c17
	ld (hl),a			;9c18   ; y se queda para la proxima
	pop hl			;9c19
	ret			;9c1a
suma_puntos:		; DE, en decimal y sin el ultimo cero
	ld a,(0e26eh)		;9c1b   ; 0, partida; FF, demostracion
	and a			;9c1e
	ret nz			;9c1f   ; en la demostracion no se puntua
	ld hl,(0e296h)		;9c20   ; los del que juega
	ld a,(hl)			;9c23
	add a,e			;9c24   ; mas los dos de abajo
	daa			;9c25   ; en decimal
	ld (hl),a			;9c26   ; guardadas
	ld e,a			;9c27
	inc hl			;9c28
	ld a,(hl)			;9c29
	adc a,d			;9c2a   ; los dos de en medio
	daa			;9c2b
	ld (hl),a			;9c2c   ; guardadas
	ld d,a			;9c2d
	inc hl			;9c2e
	ld a,(hl)			;9c2f
	adc a,000h		;9c30   ; y lo que se lleva
	daa			;9c32   ; lo que pase de seis cifras se pierde
	ld (hl),a			;9c33
	call puntos_en_casillas		;9c34   ; en casillas
	ld a,01eh		;9c37   ; el parpadeo, parado
	ld (0e2f3h),a		;9c39   ; el reloj del marcador
	xor a			;9c3c   ; que se vea
	ld (0e289h),a		;9c3d   ; el marcador: 0, se ve
	jr pinta_marcador		;9c40   ; a pintarlo
rel_marcador:		; El reloj 7: el marcador del que juega parpadea si no suma
	and a			;9c42
	ret nz			;9c43
	ld a,01eh		;9c44   ; medio segundo
	ld (de),a			;9c46
	ld hl,0e289h		;9c47   ; se ve o no
	ld a,(hl)			;9c4a
	xor 0ffh		;9c4b   ; si o no
	ld (hl),a			;9c4d
pinta_marcador:
	ld hl,(0e298h)		;9c4e   ; donde se pintan
	jp z,pinta_cifras		;9c51   ; los puntos, o nada
	jp pinta_blanco		;9c54
pinta_record:		; El record de este nivel
	call record_nivel		;9c57
	ld de,00198h		;9c5a   ; donde
	jr pinta_puntos		;9c5d   ; igual que los de un jugador
pinta_jugador:		; A: 0, el 1; 1, el 2. Desde aqui, los puntos van a el
	ld de,00058h		;9c5f
	ld hl,0e29ah		;9c62   ; sus puntos
	and a			;9c65
	jr z,pinta_puntos		;9c66
	ld de,000f8h		;9c68   ; su sitio en la pantalla
	ld hl,0e29dh		;9c6b   ; los del 2
pinta_puntos:
	ld (0e298h),de		;9c6e   ; donde se pintan
	push de			;9c72
	ld (0e296h),hl		;9c73   ; de quien son los puntos
	ld e,(hl)			;9c76   ; las cifras bajas
	inc hl			;9c77
	ld d,(hl)			;9c78
	inc hl			;9c79
	ld a,(hl)			;9c7a
	call puntos_en_casillas		;9c7b   ; HL, D y E: las seis cifras
	pop hl			;9c7e
	jp pinta_cifras		;9c7f
record_nivel:		; HL, los tres bytes del record del nivel
	ld a,(0e270h)		;9c82   ; el nivel
	ld e,a			;9c85
	add a,a			;9c86   ; por tres
	add a,e			;9c87
	ld e,a			;9c88
	ld d,000h		;9c89
	ld hl,0e2a0h		;9c8b   ; el primero
	add hl,de			;9c8e
	ret			;9c8f
pinta_dos_cifras:		; A, en decimal, en la mesa y en la posicion DE. Cifras de dos casillas de alto
	push af			;9c90
	ld c,00bh		;9c91   ; un cero delante no se pinta
	rra			;9c93   ; la decena
	rra			;9c94
	rra			;9c95
	rra			;9c96
	push de			;9c97   ; la primera
	call pinta_cifra		;9c98   ; pintada
	pop de			;9c9b
	inc de			;9c9c   ; la siguiente posicion
	pop af			;9c9d
	ld c,000h		;9c9e   ; la segunda
pinta_cifra:
	and 00fh		;9ca0
	jr nz,pinta_cifra_ya		;9ca2   ; un cero
	ld a,c			;9ca4
pinta_cifra_ya:
	add a,a			;9ca5
	ld c,a			;9ca6
	ld b,000h		;9ca7
	ld hl,0a55bh		;9ca9   ; las dos mitades
	add hl,bc			;9cac
	ld a,(hl)			;9cad
	ld (0e2dch),a		;9cae   ; la mitad de abajo
	inc hl			;9cb1
	ld a,(hl)			;9cb2
	ld hl,0e2d9h		;9cb3   ; un letrero de dos casillas, una encima de otra
	ld (hl),a			;9cb6   ; la de arriba
	dec hl			;9cb7
	ex de,hl			;9cb8
	jp pinta		;9cb9

; ----------------------------------------------------------------------
; ===== EL BONO =====
; ----------------------------------------------------------------------
multiplicador:		; Uno mas, hasta 9; y uno de bono
	ld hl,0e2adh		;9cbc   ; el multiplicador
	ld a,(hl)			;9cbf
	inc a			;9cc0
	cp 00ah		;9cc1   ; no pasa de 9
	jr z,bono		;9cc3
	ld (hl),a			;9cc5
bono:		; Uno mas, hasta 99
	ld a,(0e26eh)		;9cc6   ; 0, partida; FF, demostracion
	and a			;9cc9   ; no en la demostracion
	ret nz			;9cca
	ld hl,0e2ach		;9ccb   ; el bono
	ld a,(hl)			;9cce
	add a,001h		;9ccf   ; en decimal
	daa			;9cd1
	jr nc,bono_pon		;9cd2
	ld a,099h		;9cd4   ; 99 como mucho
bono_pon:
	ld (hl),a			;9cd6
pinta_bono:		; El bono, un cero y por cuanto se multiplica
	ld c,000h		;9cd7   ; los ceros de delante, en blanco
	ld hl,0e2aeh		;9cd9   ; las casillas del bono
	call dos_cifras		;9cdc
	inc c			;9cdf   ; ahora los ceros si se pintan
	xor a			;9ce0
	call dos_cifras		;9ce1
	ld a,00ah		;9ce4   ; otro cero y el aspa
	call dos_cifras		;9ce6
	ld a,(0e2adh)		;9ce9   ; el multiplicador
	add a,a			;9cec   ; dos bytes por cifra
	add a,05ch		;9ced
	ld c,a			;9cef
	ld b,0a5h		;9cf0
	jr nc,L_9CF5		;9cf2
	inc b			;9cf4
L_9CF5:
	ld a,(bc)			;9cf5
	ld (hl),a			;9cf6
	dec bc			;9cf7
	add hl,de			;9cf8   ; la mitad de abajo
	ld a,(bc)			;9cf9
	ld (hl),a			;9cfa
	ld de,0e2aeh		;9cfb   ; donde
	ld hl,00218h		;9cfe   ; fila 16
	jp pinta_cifras_en		;9d01
cuenta_bono:		; Al perder la bola: el bono, tantas veces como el multiplicador
	ld de,00000h		;9d04   ; repinta los puntos
	call suma_puntos		;9d07   ; al marcador
	ld a,00ch		;9d0a   ; doce cuadros por nota
	ld (0eeb2h),a		;9d0c   ; la duracion que ponen otros
	ld a,01dh		;9d0f
	call suena		;9d11   ; suena mientras dura la cuenta
	ld e,018h		;9d14   ; el paso de la cuenta, cada vez mas corto
cuenta_bono_vuelta:
	ld a,(0e2ach)		;9d16   ; desde el principio
	ld d,a			;9d19
cuenta_bono_uno:
	push de			;9d1a
	call pinta_bono		;9d1b   ; lo que queda
	pop de			;9d1e
	ld a,d			;9d1f   ; los que quedan
	ld hl,0e2ach		;9d20   ; el bono
	cp (hl)			;9d23   ; el primero no suma
	jr z,cuenta_bono_espera		;9d24
	push de			;9d26
	ld de,00100h		;9d27   ; 1.000 puntos
	call suma_puntos		;9d2a   ; al marcador
	pop de			;9d2d
cuenta_bono_espera:
	ld a,e			;9d2e
	and 03fh		;9d2f
	ld b,a			;9d31   ; los cuadros que faltan
	rrca			;9d32
	ld (0eeb2h),a		;9d33   ; la nota dura la mitad
cuenta_bono_cuadro:
	call cuadro_bola		;9d36   ; un cuadro
	djnz cuenta_bono_cuadro		;9d39
	ld a,e			;9d3b
	add a,040h		;9d3c   ; cada cuatro, dos cuadros menos
	ld e,a			;9d3e
	and 0c0h		;9d3f   ; ha dado la vuelta a los bits altos?
	jr nz,cuenta_bono_baja		;9d41
	ld a,e			;9d43
	sub 002h		;9d44   ; dos menos
	cp 008h		;9d46   ; ocho como poco
	jr c,cuenta_bono_baja		;9d48
	ld e,a			;9d4a
cuenta_bono_baja:
	ld a,d			;9d4b
	sub 001h		;9d4c   ; uno menos, en decimal
	daa			;9d4e
	ld d,a			;9d4f
	jr nc,cuenta_bono_uno		;9d50   ; hasta pasar de cero
	ld hl,0e2adh		;9d52   ; otra vez, si el multiplicador es mayor
	dec (hl)			;9d55   ; una vuelta menos
	jr nz,cuenta_bono_vuelta		;9d56
	xor a			;9d58   ; calla
	jp suena		;9d59
pinta_bolas:
	call bolas_de		;9d5c
	ld a,(hl)			;9d5f
	ld c,001h		;9d60
	ld hl,0e2e0h		;9d62   ; su cifra
	call dos_cifras		;9d65
	ld de,0e2deh		;9d68   ; las casillas de las bolas
	ld hl,00298h		;9d6b   ; donde
	jp pinta_cifras_en		;9d6e
bolas_de:		; HL, las bolas que le quedan al que juega
	ld a,(0e27eh)		;9d71   ; quien juega: 0 o 1
	ld e,a			;9d74
	ld d,000h		;9d75
	ld hl,0e273h		;9d77   ; las bolas del 1 y del 2
	add hl,de			;9d7a
	ret			;9d7b

; ----------------------------------------------------------------------
; ===== LAS CIFRAS =====
; ----------------------------------------------------------------------
puntos_en_casillas:		; A, D y E: seis cifras, y el cero del final
	exx			;9d7c
	ld hl,0e2bch		;9d7d   ; las siete mitades de arriba, y detras las siete de abajo
	ld c,000h		;9d80   ; los ceros de delante no se pintan
	call dos_cifras		;9d82   ; las dos primeras
	exx			;9d85
	ld a,d			;9d86
	exx			;9d87
	call dos_cifras		;9d88   ; las de en medio
	exx			;9d8b
	ld a,e			;9d8c
	exx			;9d8d
	call dos_cifras		;9d8e   ; y las ultimas
	ld (hl),025h		;9d91   ; el ultimo cero es fijo
	add hl,de			;9d93
	ld (hl),022h		;9d94   ; y su mitad de abajo
	exx			;9d96
	ret			;9d97
dos_cifras:		; Las dos cifras de A, en dos filas de siete casillas
	ld b,a			;9d98
	rlca			;9d99   ; la cifra de la izquierda
	rlca			;9d9a
	rlca			;9d9b
	rlca			;9d9c
	call una_cifra		;9d9d   ; pintada
	ld a,b			;9da0   ; y la de la derecha
una_cifra:
	and 00fh		;9da1
	jr nz,$+9		;9da3   ; a 9DAC, dentro del cp: `inc c`
	inc c			;9da5   ; ya ha salido alguna?
	dec c			;9da6
	jr nz,$+5		;9da7
	ld a,00bh		;9da9   ; no: en blanco
	cp 00ch		;9dab   ; escondido, `inc c`: ya ha salido una
	add a,a			;9dad
	add a,05bh		;9dae   ; las dos mitades
	ld e,a			;9db0
	ld a,0a5h		;9db1   ; A55B mas el doble
	adc a,000h		;9db3
	ld d,a			;9db5
	ld a,(de)			;9db6   ; la de arriba
	inc de			;9db7
	push af			;9db8
	ld a,(de)			;9db9   ; y la de abajo
	ld (hl),a			;9dba
	pop af			;9dbb   ; la de arriba
	ld de,00007h		;9dbc
	add hl,de			;9dbf
	ld (hl),a			;9dc0   ; siete mas alla
	sbc hl,de		;9dc1
	inc hl			;9dc3
	ret			;9dc4
pinta_blanco:		; En vez de los puntos, nada
	ld de,0e2cah		;9dc5   ; siete blancos y otros siete
	jr pinta_cifras_en		;9dc8
pinta_cifras:
	ld de,0e2bch		;9dca   ; las casillas de los puntos
pinta_cifras_en:		; Siete casillas y otras siete debajo
	ld bc,(0f3c7h)		;9dcd   ; la tabla de nombres
	add hl,bc			;9dd1   ; donde toca
	ld a,(00007h)		;9dd2
	ld c,a			;9dd5
	ex af,af'			;9dd6   ; A' lleva la cuenta de las filas
pinta_cifras_fila:
	call 00053h		;9dd7   ; BIOS SETWRT - Enables VDP to write
	ex de,hl			;9dda
	ld b,007h		;9ddb   ; siete
pinta_cifras_byte:
	outi		;9ddd
	jr nz,pinta_cifras_byte		;9ddf
	scf			;9de1   ; la primera vez, sin acarreo
	ex af,af'			;9de2
	ret c			;9de3   ; ya van las dos
	ld a,e			;9de4   ; la fila siguiente
	add a,020h		;9de5   ; 32 casillas
	ld e,a			;9de7
	jr nc,pinta_cifras_otra		;9de8
	inc d			;9dea
pinta_cifras_otra:
	ex de,hl			;9deb
	jr pinta_cifras_fila		;9dec

; ----------------------------------------------------------------------
; ===== SPRITES =====
; ----------------------------------------------------------------------
sprite_c:		; HL, los atributos del sprite C
	ld hl,(0f3cdh)		;9dee   ; los atributos de los sprites
	ld l,c			;9df1   ; cuatro bytes
	sla l		;9df2
L_9DF4:
	sla l		;9df4
	ret			;9df6
sprite_dibujo:		; Cambia el dibujo del sprite C por A
	call sprite_c		;9df7   ; su sitio en la VRAM
	jr sprite_byte_2		;9dfa
sprite_sitio:		; Lo pone en el alto E y la columna D
	call sprite_c		;9dfc   ; su sitio en la VRAM
	ld a,e			;9dff
	call 0004dh		;9e00   ; BIOS WRTVRM - Writes data in VRAM
	ld a,d			;9e03
	jr sprite_byte_1		;9e04
sprite_color:
	call sprite_c		;9e06   ; su sitio en la VRAM
	inc hl			;9e09
sprite_byte_2:
	inc hl			;9e0a
sprite_byte_1:
	inc hl			;9e0b
	jp 0004dh		;9e0c   ; BIOS WRTVRM - Writes data in VRAM
esconde_sprites:
	ld c,01fh		;9e0f
esconde_sprite:
	call sprite_c		;9e11   ; los 32
	ld a,0c0h		;9e14   ; 192, por debajo de lo que se ve
	call 0004dh		;9e16   ; BIOS WRTVRM - Writes data in VRAM
	dec c			;9e19
	jp p,esconde_sprite		;9e1a
	ret			;9e1d
espejo:		; B bytes de HL, vistos en un espejo, a DE
	push bc			;9e1e
	xor a			;9e1f
	ld c,(hl)			;9e20   ; el dibujo
	inc hl			;9e21
	ld b,008h		;9e22   ; ocho puntos
espejo_bit:
	rl c		;9e24
	rra			;9e26
	djnz espejo_bit		;9e27
	ld (de),a			;9e29   ; el byte, del reves
	inc de			;9e2a
	pop bc			;9e2b
	djnz espejo		;9e2c   ; otro byte
	ret			;9e2e

; ----------------------------------------------------------------------
; ===== PREPARAR LA MAQUINA =====
; ----------------------------------------------------------------------
prepara:		; Las tablas de cuentas, las variables y la pantalla
	ld hl,0c800h		;9e2f   ; de C800 a EED1, a cero
	ld de,0c801h		;9e32   ; los cuadrados
	ld bc,026d1h		;9e35
	ld (hl),000h		;9e38
	ldir		;9e3a
	ld hl,0c800h		;9e3c   ; los cuadrados de 0 a 255
prepara_cuadrado:
	push hl			;9e3f
	ld a,l			;9e40   ; el numero
	ld e,a			;9e41
	call por		;9e42   ; por si mismo
	ex de,hl			;9e45
	pop hl			;9e46
	ld (hl),e			;9e47   ; el bajo
	inc h			;9e48
	ld (hl),d			;9e49   ; el byte alto, 256 mas alla
	dec h			;9e4a
	inc l			;9e4b
	jr nz,prepara_cuadrado		;9e4c
	xor a			;9e4e   ; las arcotangentes
	ld de,0ca00h		;9e4f   ; las arcotangentes
	ld hl,08ed8h		;9e52
prepara_arco:
	ld b,(hl)			;9e55   ; cuantas veces se repite
prepara_arco_otra:
	ld (de),a			;9e56
	inc e			;9e57
	djnz prepara_arco_otra		;9e58
	inc hl			;9e5a   ; el angulo siguiente
	inc a			;9e5b
	cp 021h		;9e5c   ; de 0 a 32: 45 grados
	jr nz,prepara_arco		;9e5e
	and a			;9e60   ; el seno: media vuelta, desde el medio hacia los lados
	ld bc,08f38h		;9e61
	ld de,0cb40h		;9e64   ; los senos
	ld hl,0cb3fh		;9e67   ; los senos, hacia atras
prepara_seno:
	ld a,(bc)			;9e6a   ; el mismo valor
	ld (de),a			;9e6b   ; a un lado
	ld (hl),a			;9e6c   ; y al otro
	dec bc			;9e6d
	inc de			;9e6e   ; hacia delante
	jr z,prepara_seno_otra		;9e6f
	dec l			;9e71   ; y hacia atras
	jr prepara_seno		;9e72
prepara_seno_otra:
	ld bc,00080h		;9e74   ; la otra media, igual
	ldir		;9e77
	call prepara_posturas		;9e79   ; las posturas de los flippers
	ld c,008h		;9e7c   ; el borde de la bola, corrido de 0 a 7 puntos
	ld ix,0ccaeh		;9e7e   ; ocho posturas
prepara_bola:
	ld b,009h		;9e82   ; nueve filas
	ld hl,08afch		;9e84
prepara_bola_fila:
	ld a,c			;9e87   ; cuantas veces hay que correrla
	ld e,(hl)			;9e88
	inc hl			;9e89
	ld d,(hl)			;9e8a
	inc hl			;9e8b
	ex de,hl			;9e8c
prepara_bola_corre:
	dec a			;9e8d
	jr z,prepara_bola_pon		;9e8e
	add hl,hl			;9e90   ; un punto a la izquierda
	jr prepara_bola_corre		;9e91
prepara_bola_pon:
	ld (ix+000h),h		;9e93   ; la columna izquierda
	ld (ix+009h),l		;9e96   ; y la derecha
	ex de,hl			;9e99
	inc ix		;9e9a
	djnz prepara_bola_fila		;9e9c
	ld de,00009h		;9e9e   ; deja sitio a la segunda columna
	add ix,de		;9ea1
	dec c			;9ea3   ; de la ultima a la primera
	jr nz,prepara_bola		;9ea4
	ld hl,007c0h		;9ea6   ; la mitad de la direccion de la trampa: ver 999C
	ld (0e271h),hl		;9ea9   ; media direccion de la trampa
	ld hl,0e2cah		;9eac   ; los puntos en blanco
	ld de,0e2cbh		;9eaf   ; siete blancos y otros siete
	ld bc,0000dh		;9eb2
	push bc			;9eb5
	ld (hl),05bh		;9eb6   ; un hueco
	ldir		;9eb8
	xor a			;9eba
	ld (0f3dbh),a		;9ebb   ; sin el ruido de las teclas
	ld (0e2ddh),a		;9ebe   ; el letrero de una cifra: una casilla...
	inc a			;9ec1   ; que vale uno
	ld (0cc8ch),a		;9ec2   ; los pasos hasta la gravedad
	ld (0f3ebh),a		;9ec5   ; el fondo de los textos, negro
	ld (0e2d8h),a		;9ec8   ; el letrero de una cifra: una casilla
	ld hl,0011fh		;9ecb   ; 31 mas alla, la otra, y el final
	ld (0e2dah),hl		;9ece   ; el salto a la fila de abajo
	ld hl,0e2deh		;9ed1   ; el letrero de las bolas
	ld de,0e2dfh		;9ed4   ; las casillas de las bolas
	pop bc			;9ed7
	ld (hl),a			;9ed8
	ldir		;9ed9
	call 00072h		;9edb   ; BIOS INIGRP - Switches to SCREEN 2 (high resolution screen with 256*192 pixels) | SCREEN 2
	ld hl,0f3e0h		;9ede   ; sprites de 16 por 16
	ld a,(hl)			;9ee1
	or 002h		;9ee2
	ld (hl),a			;9ee4
	call 00069h		;9ee5   ; BIOS CLRSPR - Initialises all sprites
	xor a			;9ee8
	ld de,0bddbh		;9ee9   ; los 64 dibujos
	ld hl,(0f3cfh)		;9eec   ; los dibujos de los sprites
	ld bc,0021bh		;9eef
	call descomprime_0		;9ef2   ; lo que ocupan en la ROM
	di			;9ef5   ; el gancho, con la interrupcion cerrada
	ld a,0c3h		;9ef6
	ld (0fd9fh),a		;9ef8   ; jp 9B10
	ld hl,interrupcion		;9efb
	ld (0fda0h),hl		;9efe   ; el gancho de la interrupcion
	ei			;9f01

; ----------------------------------------------------------------------
; ===== PREPARAR LA MESA =====
; ----------------------------------------------------------------------
prepara_mesa:		; Los graficos de la mesa y una partida nueva
	call 00041h		;9f02   ; BIOS DISSCR - Inhibits the screen display
	ld hl,0ad78h		;9f05   ; cinco trozos de dibujos: largo, destino y bytes
mesa_graficos:
	ld a,(hl)			;9f08
	inc hl			;9f09
	ld c,a			;9f0a   ; cuantos bytes
	ld b,(hl)			;9f0b
	inc hl			;9f0c
	or b			;9f0d
	jr z,mesa_espejos		;9f0e   ; un largo de cero: el final
	ld e,(hl)			;9f10   ; donde
	inc hl			;9f11
	ld d,(hl)			;9f12
	inc hl			;9f13
	ldir		;9f14   ; copiados
	jr mesa_graficos		;9f16
mesa_espejos:
	ld hl,0cf87h		;9f18   ; los del flipper derecho son los del izquierdo en un espejo
	ld de,0cfefh		;9f1b   ; las casillas del flipper derecho
	ld b,068h		;9f1e   ; 13 casillas
	call espejo		;9f20
	ld hl,0d057h		;9f23
	ld de,0d06fh		;9f26
	ld b,018h		;9f29   ; tres
	push bc			;9f2b
	call espejo		;9f2c
	ld hl,0d097h		;9f2f   ; y los de los botones redondos encendidos
	ld de,0d0afh		;9f32
	pop bc			;9f35
	call espejo		;9f36
	ld hl,0d0dfh		;9f39   ; las letras A, B y C y las flechas, otra vez con otros colores
	ld de,0d14fh		;9f3c
	ld bc,00030h		;9f3f
	ldir		;9f42
	ld de,(0f3cbh)		;9f44   ; a la pantalla, en los tres tercios
	ld b,003h		;9f48   ; tres veces
mesa_tercio:
	push bc			;9f4a
	ld bc,00800h		;9f4b
	ld hl,0ce57h		;9f4e   ; los dibujos de las casillas
	push bc			;9f51
	push de			;9f52
	call 0005ch		;9f53   ; BIOS LDIRVM - Block transfers to VRAM from memory | 2 KB
	pop hl			;9f56
	pop bc			;9f57
	add hl,bc			;9f58   ; al tercio siguiente
	ex de,hl			;9f59
	pop bc			;9f5a
	djnz mesa_tercio		;9f5b
	ld b,003h		;9f5d   ; y los colores
	ld hl,(0f3c9h)		;9f5f   ; la de colores
mesa_color_tercio:
	push bc			;9f62
	call colores		;9f63   ; los 256 colores
	pop bc			;9f66
	djnz mesa_color_tercio		;9f67
	jp partida_nueva		;9f69
colores:		; La tabla de colores, encogida: 5n c a b son c + 256 n parejas a b
	ld a,h			;9f6c
	add a,008h		;9f6d   ; 2 KB
	ld c,a			;9f6f   ; el final
	ld de,0b4b6h		;9f70
colores_byte:
	ld a,h			;9f73
	cp c			;9f74
	ret z			;9f75   ; ya
	ld a,(de)			;9f76
	and 0f0h		;9f77
	cp 050h		;9f79   ; una pareja repetida?
	jr z,colores_pareja		;9f7b
	ld a,(de)			;9f7d
	call 0004dh		;9f7e   ; BIOS WRTVRM - Writes data in VRAM
	inc de			;9f81   ; a la VRAM
	inc hl			;9f82
	jr colores_byte		;9f83
colores_pareja:
	push bc			;9f85
	ld a,(de)			;9f86
	and 00fh		;9f87   ; los grupos de 256
	ld c,a			;9f89
	inc de			;9f8a
	ld a,(de)			;9f8b   ; y los sueltos
	ld b,a			;9f8c
	inc de			;9f8d
	ld a,(de)			;9f8e   ; los dos bytes
	ex af,af'			;9f8f   ; el segundo byte, en A'
	inc de			;9f90
	ld a,(de)			;9f91
	inc de			;9f92
	ex af,af'			;9f93
colores_repite:
	call 0004dh		;9f94   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;9f97
	ex af,af'			;9f98
	call 0004dh		;9f99   ; BIOS WRTVRM - Writes data in VRAM
	ex af,af'			;9f9c   ; los dos, por turnos
	inc hl			;9f9d
	djnz colores_repite		;9f9e
	dec c			;9fa0   ; otros 256
	jp p,colores_repite		;9fa1
	pop bc			;9fa4
	jr colores_byte		;9fa5
partida_nueva:
	ld hl,0b620h		;9fa7   ; en la RAM, unas casillas chocan con otra forma de la que se ve
	ld de,0cf87h		;9faa   ; las casillas 26 en adelante
	ld bc,00098h		;9fad
	ldir		;9fb0
	ld a,(0e26eh)		;9fb2   ; la demostracion?
	inc a			;9fb5
	ld (0e273h),a		;9fb6   ; las bolas del 1 y del 2
	jr z,marcadores		;9fb9
	xor a			;9fbb   ; cero
	ld (0e27eh),a		;9fbc   ; empieza el 1
	ld l,a			;9fbf
	ld h,a			;9fc0
	ld (0e29ah),hl		;9fc1   ; los puntos, a cero
	ld (0e29ch),hl		;9fc4   ; sus dos cifras altas y las bajas del 2
	ld (0e29eh),hl		;9fc7   ; los puntos del 2
	ld a,(0e26fh)		;9fca   ; uno o dos
	ld c,a			;9fcd
	add a,a			;9fce   ; tres bolas para el 2, si juega
	add a,c			;9fcf
	ld h,a			;9fd0
	ld l,003h		;9fd1   ; y tres para el 1
	ld (0e273h),hl		;9fd3   ; las bolas del 1 y del 2
marcadores:
	ld a,001h		;9fd6   ; el fondo del marcador
	ld hl,(0f3c7h)		;9fd8   ; toda la pantalla
	ld bc,00300h		;9fdb
	call 00056h		;9fde   ; BIOS FILVRM - Fills VRAM with value
	ld de,0a612h		;9fe1   ; los letreros
	ld hl,00018h		;9fe4   ; desde la columna 24
	call pinta		;9fe7
	call pinta_record		;9fea   ; el record
	ld a,001h		;9fed   ; los puntos del 2
	call pinta_jugador		;9fef
	ld a,(0e26fh)		;9ff2   ; 0, un jugador; 1, dos
	and a			;9ff5
	jr nz,marcadores_1		;9ff6   ; hay jugador 2?
	ld hl,000f8h		;9ff8   ; no: en blanco
	call pinta_blanco		;9ffb
marcadores_1:
	xor a			;9ffe
	call pinta_jugador		;9fff
mesa_nueva:		; La mesa como al principio, para cada bola
	xor a			;a002
	ld hl,0e2ech		;a003   ; los relojes, parados
	ld de,0e2edh		;a006   ; los relojes
	ld bc,00015h		;a009
	ld (hl),a			;a00c   ; veintidos
	ldir		;a00d
	ld l,a			;a00f
	ld h,a			;a010
	ld (0e275h),hl		;a011   ; los mandos de la demostracion
	ld (0e277h),hl		;a014   ; los mandos de la demostracion
	ld (0e280h),a		;a017   ; ni una letra encendida
	ld (0e281h),hl		;a01a   ; las letras que faltan para el multiplicador
	ld (0e283h),a		;a01d   ; el aviso
	ld (0e284h),a		;a020   ; el hoyo, a 1.000
	ld (0e285h),a		;a023   ; sin EXTRA
	ld (0e28bh),hl		;a026   ; los flippers, abajo
	ld (0e2ach),a		;a029   ; el bono
	ld (0cc8dh),a		;a02c   ; los cuadros desde que se perdio
	ld (0cc8eh),hl		;a02f   ; esta en una zona?
	ld (0ccadh),a		;a032   ; los cuadros que sigue retenida
	inc a			;a035
	ld (0e28ah),a		;a036   ; la diana que sube, a 1.000
	ld (0e2adh),a		;a039   ; el multiplicador, a 1
	ld (0e2ach),a		;a03c   ; y el bono, a 1
	call pinta_bono		;a03f
	ld hl,0a2c8h		;a042   ; los cinco sitios que retienen la bola
	ld de,0e313h		;a045   ; los cinco sitios que retienen
	ld bc,00028h		;a048
	ldir		;a04b
	ld hl,0a3d8h		;a04d   ; las tres frutas
	ld de,0e33bh		;a050   ; la fruta 1
	ld bc,00030h		;a053
	ldir		;a056
	ld a,003h		;a058   ; la pantalla de abajo
	ld (0cc8bh),a		;a05a   ; la pantalla, de 0 a 3
	ld a,03ch		;a05d   ; que empieza en la fila 60
	ld (0e26bh),a		;a05f   ; la fila que hay arriba en la pantalla
	ld hl,(0f3cdh)		;a062   ; los 32 sprites
	ld bc,0e36bh		;a065   ; las filas de los sprites
	ld de,0a478h		;a068
	exx			;a06b
	ld b,020h		;a06c
mesa_sprite:
	exx			;a06e
	push hl			;a06f
	ld a,(de)			;a070   ; el alto en la mesa, de dos bytes
	inc de			;a071
	ld h,a			;a072   ; primero el byte alto
	ld a,(de)			;a073
	inc de			;a074
	ld l,a			;a075
	add hl,hl			;a076   ; por 32
	add hl,hl			;a077
	add hl,hl			;a078
	add hl,hl			;a079
	add hl,hl			;a07a
	push af			;a07b   ; el bajo, a salvo
	ld a,h			;a07c   ; la fila
	ld (bc),a			;a07d
	inc bc			;a07e
	pop af			;a07f
	and 007h		;a080   ; y los puntos que sobran
	ld (bc),a			;a082   ; guardados
	inc bc			;a083
	pop hl			;a084
	inc hl			;a085
	ld a,(de)			;a086   ; la columna
	call 0004dh		;a087   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;a08a
	inc de			;a08b
	ld a,(de)			;a08c   ; el dibujo
	call 0004dh		;a08d   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;a090
	inc de			;a091
	ld a,(de)			;a092   ; el color
	call 0004dh		;a093   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;a096   ; uno detras de otro
	inc de			;a097
	exx			;a098
	djnz mesa_sprite		;a099
	ld hl,0e3abh		;a09b   ; la mesa, llena de pared
	ld de,0e3ach		;a09e   ; con pared
	ld bc,00bffh		;a0a1
	ld (hl),0ffh		;a0a4
	ldir		;a0a6
	ld hl,0b6b8h		;a0a8   ; las 86 filas
	ld de,0e3adh		;a0ab   ; desde la columna 2
	ld b,056h		;a0ae   ; las filas de la mesa
mesa_fila:
	push bc			;a0b0
	ld b,012h		;a0b1   ; dieciocho casillas
mesa_casilla:
	ld a,(hl)			;a0b3
	and a			;a0b4   ; un 0 lleva detras cuantos huecos
	jr nz,mesa_una		;a0b5
	inc hl			;a0b7
	ld c,(hl)			;a0b8   ; cuantos
	inc hl			;a0b9
mesa_huecos:
	ld (de),a			;a0ba
	inc de			;a0bb
	dec b			;a0bc   ; una casilla menos en la fila
	dec c			;a0bd
	jr nz,mesa_huecos		;a0be
	inc b			;a0c0   ; el djnz de abajo resta otra
	jr mesa_casilla_otra		;a0c1
mesa_una:
	dec a			;a0c3   ; un 1 es un hueco solo
	jr z,mesa_pon		;a0c4
	inc a			;a0c6
mesa_pon:
	ld (de),a			;a0c7
	inc hl			;a0c8
	inc de			;a0c9
mesa_casilla_otra:
	djnz mesa_casilla		;a0ca
	ld a,0feh		;a0cc   ; la pared que separa el carril de lanzar
	ld (de),a			;a0ce
	inc de			;a0cf
	xor a			;a0d0   ; y el carril
	ld (de),a			;a0d1
	push hl			;a0d2
	ld hl,0000dh		;a0d3   ; a la fila siguiente
	add hl,de			;a0d6
	ex de,hl			;a0d7   ; doce casillas mas
	pop hl			;a0d8
	pop bc			;a0d9
	djnz mesa_fila		;a0da
	ld c,00ch		;a0dc   ; los siete botones, apagados
mesa_boton:
	push bc			;a0de
	xor a			;a0df
	call pinta_boton		;a0e0   ; a oscuras
	pop bc			;a0e3
	dec c			;a0e4   ; de dos en dos
	dec c			;a0e5
	jp p,mesa_boton		;a0e6
	ld de,0a538h		;a0e9   ; el tejado
	ld hl,00014h		;a0ec
	call pinta		;a0ef
	ld de,0a54bh		;a0f2   ; el de la pantalla 3
	ld hl,00814h		;a0f5
	call pinta		;a0f8
	ld de,0a557h		;a0fb   ; el muelle
	ld hl,009d4h		;a0fe
	call pinta		;a101
	ld hl,0e3abh		;a104   ; hasta aqui, lo que se ve es lo que choca: el mapa es una copia
	ld de,0d657h		;a107
	ld bc,00c00h		;a10a
	ldir		;a10d   ; 96 filas
	ld de,0a518h		;a10f   ; las letras, que ya no chocan
	ld hl,002c5h		;a112
	call pinta		;a115
	ld de,0a2a8h		;a118   ; las de la pantalla 3
	ld hl,00649h		;a11b
	call pinta		;a11e
	ld de,0a39ah		;a121   ; "SCORE" y sus ceros
	ld hl,00168h		;a124
	call pinta		;a127
	xor a			;a12a
	call valor_hoyo		;a12b   ; el valor del hoyo
	ld de,0a3c7h		;a12e   ; el marcador de la diana que sube
	ld hl,00686h		;a131
	call pinta		;a134
	ld de,0e353h		;a137   ; las tres ventanas
	ld hl,00407h		;a13a
	call pinta		;a13d
	ld de,0e35bh		;a140   ; la ventana 2
	ld hl,0040ah		;a143
	call pinta		;a146
	ld de,0e363h		;a149   ; la ventana 3
	ld hl,0040dh		;a14c
	call pinta		;a14f
	ld de,0a573h		;a152   ; "CLOSE TO THE EDGE"
	ld hl,00926h		;a155
	call pinta		;a158
	ld bc,00001h		;a15b   ; los dos flippers
mesa_flipper:
	push bc			;a15e
	ld a,003h		;a15f   ; abajo
	call flipper_a_la_mesa		;a161   ; abajo
	pop bc			;a164
	dec c			;a165
	jp p,mesa_flipper		;a166
	call abc_apagadas		;a169   ; los letreros de A, B y C, apagados
	call hoyo_cierra		;a16c   ; el hoyo, cerrado
	call levanta_todas		;a16f   ; todas las dianas, en pie
	call abc_abajo_apagadas		;a172
	call hoyo_izq_baja		;a175   ; el hoyo de la izquierda, hacia abajo
	call desvio_cierra		;a178   ; la puerta, cerrada
	call pinta_mesa		;a17b   ; a la pantalla
	call pantalla_datos		;a17e
	ld hl,0a587h		;a181   ; las casillas con premio, en el mapa
mesa_clave:
	ld a,(hl)			;a184
	cp 0ffh		;a185   ; el final
	jr z,mesa_lista		;a187
	inc hl			;a189
	ld e,(hl)			;a18a   ; la direccion
	inc hl			;a18b
	ld d,(hl)			;a18c
	inc hl			;a18d   ; en el mapa
	ld (de),a			;a18e   ; dos de las direcciones, 9B1D y 9BA5, son del propio programa: en la ROM no pasa nada, y en RAM lo estropean
	jr mesa_clave		;a18f
mesa_lista:
	call calla		;a191
	ld a,(0e26eh)		;a194   ; 1 jugando, y 0 en la demostracion
	inc a			;a197
	ld (0e2f3h),a		;a198   ; el marcador empieza a parpadear
	call pinta_bolas		;a19b
	ld hl,0a2eah		;a19e   ; la bola, en el carril
	ld e,(hl)			;a1a1
	dec hl			;a1a2
	ld l,(hl)			;a1a3   ; su columna
	call bola_pon		;a1a4   ; ahi se queda
	jp 00044h		;a1a7   ; BIOS ENASCR - Displays the screen

; ----------------------------------------------------------------------
; DATOS casillas_izq: Los cuatro dibujos del flipper izquierdo: dos filas de
;   tres casillas
;   0xa1aa..0xa1c2  (24 bytes)

; ----------------------------------------------------------------------
; ===== DATOS DE LA MESA =====
; ----------------------------------------------------------------------
DATA_casillas_izq:
	defb 000h,000h,000h,02bh,02ch,02dh	; a1aa
	defb 02bh,02ch,02dh,000h,000h,000h	; a1b0
	defb 02eh,02fh,030h,031h,032h,000h	; a1b6
	defb 026h,027h,000h,028h,029h,02ah	; a1bc

; ----------------------------------------------------------------------
; DATOS casillas_der: Los del derecho
;   0xa1c2..0xa1da  (24 bytes)
DATA_casillas_der:
	defb 000h,000h,000h,03ah,039h,038h	; a1c2
	defb 03ah,039h,038h,000h,000h,000h	; a1c8
	defb 03dh,03ch,03bh,000h,03fh,03eh	; a1ce
	defb 000h,034h,033h,037h,036h,035h	; a1d4

; ----------------------------------------------------------------------
; DATOS sitio_izq: Donde va el izquierdo, en cada pantalla
;   0xa1da..0xa1e2  (8 bytes)
DATA_sitio_izq:
	defw 00227h,00227h,00225h,00267h	; a1da

; ----------------------------------------------------------------------
; DATOS sitio_der: Y el derecho
;   0xa1e2..0xa1ea  (8 bytes)
DATA_sitio_der:
	defw 0022ch,0022ch,0022ah,0026ch	; a1e2

; ----------------------------------------------------------------------
; DATOS pantallas_mesa: Las cuatro pantallas en la mesa que se ve
;   0xa1ea..0xa1f2  (8 bytes)
DATA_pantallas_mesa:
	defw 0e3abh,0e62bh,0e8abh,0eb2bh	; a1ea

; ----------------------------------------------------------------------
; DATOS pantallas_mapa: Y en el mapa de choques
;   0xa1f2..0xa1fa  (8 bytes)
DATA_pantallas_mapa:
	defw 0d657h,0d8d7h,0db57h,0ddd7h	; a1f2

; ----------------------------------------------------------------------
; DATOS muelle_sprites: El muelle en cuatro alturas: alto y dibujo de sus tres
;   sprites
;   0xa1fa..0xa212  (24 bytes)
DATA_muelle_sprites:
	defb 0a3h,060h,0a9h,060h,0afh,060h	; a1fa
	defb 09dh,05ch,0a6h,05ch,0afh,05ch	; a200
	defb 097h,058h,0a3h,058h,0afh,058h	; a206
	defb 091h,054h,0a0h,054h,0afh,054h	; a20c

; ----------------------------------------------------------------------
; DATOS t_relojes: Las rutinas de los 22 relojes
;   0xa212..0xa23e  (44 bytes)
DATA_t_relojes:
	defw 09303h,09303h,09303h,09303h,09303h,09303h,09303h,09c42h	; a212
	defw 0951ah,0951ah,0951ah,0951ah,0968dh,097b0h,09848h,09852h	; a222
	defw 0985ch,0992eh,0993eh,09395h,09491h,0997eh	; a232

; ----------------------------------------------------------------------
; DATOS let_boton_si: Un boton redondo, encendido
;   0xa23e..0xa24d  (15 bytes)
DATA_let_boton_si:
	defb 003h,048h,04eh,04bh,01dh	; a23e
	defb 003h,04ah,050h,04dh,01dh	; a243
	defb 003h,049h,04fh,04ch,000h	; a248

; ----------------------------------------------------------------------
; DATOS let_boton_no: Y apagado
;   0xa24d..0xa25c  (15 bytes)
DATA_let_boton_no:
	defb 003h,040h,046h,043h,01dh	; a24d
	defb 003h,042h,050h,045h,01dh	; a252
	defb 003h,041h,047h,044h,000h	; a257

; ----------------------------------------------------------------------
; DATOS let_a_si: La A encendida
;   0xa25c..0xa25f  (3 bytes)
DATA_let_a_si:
	defb 001h,05fh,000h	; a25c

; ----------------------------------------------------------------------
; DATOS let_b_si: La B encendida
;   0xa25f..0xa262  (3 bytes)
DATA_let_b_si:
	defb 001h,060h,000h	; a25f

; ----------------------------------------------------------------------
; DATOS let_abc_si: A, B y C de la pantalla 1, encendidas
;   0xa262..0xa269  (7 bytes)
DATA_let_abc_si:
	defb 005h,05fh,07dh,060h,07dh,061h,000h	; a262

; ----------------------------------------------------------------------
; DATOS let_abc_no: Apagadas
;   0xa269..0xa270  (7 bytes)
DATA_let_abc_no:
	defb 005h,051h,07dh,052h,07dh,053h,000h	; a269

; ----------------------------------------------------------------------
; DATOS let_sueltas: La A y la B apagadas, sueltas. No las senala nadie
;   0xa270..0xa276  (6 bytes)
DATA_let_sueltas:
	defb 001h,051h,000h,001h,052h,000h	; a270

; ----------------------------------------------------------------------
; DATOS let_abc3_si: A, B y C de la pantalla 3, encendidas. Los tres ultimos
;   bytes son tambien la C sola (0xA27C)
;   0xa276..0xa27f  (9 bytes)
DATA_let_abc3_si:
	defb 001h,05fh,004h,001h,060h,001h,001h,061h,000h	; a276  ._..`..a.

; ----------------------------------------------------------------------
; DATOS let_abc3_no: Apagadas
;   0xa27f..0xa288  (9 bytes)
DATA_let_abc3_no:
	defb 001h,051h,004h,001h,052h,001h,001h,053h,000h	; a27f  .Q..R..S.

; ----------------------------------------------------------------------
; DATOS let_abc4_si: Las de la pantalla 4, encendidas
;   0xa288..0xa290  (8 bytes)
DATA_let_abc4_si:
	defb 003h,060h,0adh,05fh,00eh,001h,061h,000h	; a288  .`._..a.

; ----------------------------------------------------------------------
; DATOS let_abc4_no: Apagadas
;   0xa290..0xa298  (8 bytes)
DATA_let_abc4_no:
	defb 003h,052h,0adh,051h,00eh,001h,053h,000h	; a290  .R.Q..S.

; ----------------------------------------------------------------------
; DATOS let_a_flecha: La A de la pantalla 3 y su flecha, encendidas
;   0xa298..0xa29c  (4 bytes)
DATA_let_a_flecha:
	defb 002h,05fh,063h,000h	; a298

; ----------------------------------------------------------------------
; DATOS let_b_flecha: La B y la suya
;   0xa29c..0xa2a2  (6 bytes)
DATA_let_b_flecha:
	defb 001h,062h,01fh,001h,060h,000h	; a29c

; ----------------------------------------------------------------------
; DATOS let_c_flecha: La C y la suya
;   0xa2a2..0xa2a8  (6 bytes)
DATA_let_c_flecha:
	defb 001h,062h,01fh,001h,061h,000h	; a2a2

; ----------------------------------------------------------------------
; DATOS let_flechas: Las tres, apagadas
;   0xa2a8..0xa2b8  (16 bytes)
DATA_let_flechas:
	defb 001h,054h,004h,001h,054h,01ah,001h,053h,004h,001h,052h,021h,002h,051h,055h,000h	; a2a8  .T..T..S..R!.QU.

; ----------------------------------------------------------------------
; DATOS giro_molinete: Los cuatro dibujos de cada molinete
;   0xa2b8..0xa2c8  (16 bytes)
DATA_giro_molinete:
	defb 034h,030h,02ch,030h	; a2b8
	defb 028h,024h,020h,024h	; a2bc
	defb 034h,030h,02ch,030h	; a2c0
	defb 040h,03ch,038h,03ch	; a2c4

; ----------------------------------------------------------------------
; DATOS retienen: Los cinco sitios que retienen la bola: encendido, columna,
;   alto, velocidad de lado y de alto, sonido y puntos
;   0xa2c8..0xa2f0  (40 bytes)
DATA_retienen:
	defb 0ffh,09ah,031h,000h,0c1h,001h	; a2c8
	defw 00000h	; a2ce
	defw 05700h	; a2d0
	defw 003a9h	; a2d2
	defw 0ffc1h	; a2d4
	defw 00000h	; a2d6
	defw 05700h	; a2d8
	defw 00309h	; a2da
	defw 0ffc1h	; a2dc
	defw 00000h	; a2de
	defw 015ffh	; a2e0
	defw 00028h	; a2e2
	defw 0ff88h	; a2e4
	defw 00300h	; a2e6
	defw 098ffh	; a2e8
	defw 00029h	; a2ea
	defw 0ff15h	; a2ec
	defw 00000h	; a2ee

; ----------------------------------------------------------------------
; DATOS let_paso_sube: El paso entre las pantallas 1 y 2: dos flechas hacia
;   arriba
;   0xa2f0..0xa2f8  (8 bytes)
DATA_let_paso_sube:
	defb 002h,062h,062h,05eh,002h,062h,062h,000h	; a2f0  .bb^.bb.

; ----------------------------------------------------------------------
; DATOS let_paso_baja: Dos flechas hacia abajo
;   0xa2f8..0xa300  (8 bytes)
DATA_let_paso_baja:
	defb 002h,000h,000h,05eh,002h,064h,064h,000h	; a2f8  ...^.dd.

; ----------------------------------------------------------------------
; DATOS let_paso_nada: Sin flechas
;   0xa300..0xa308  (8 bytes)
DATA_let_paso_nada:
	defb 002h,000h,000h,05eh,002h,000h,000h,000h	; a300  ...^....

; ----------------------------------------------------------------------
; DATOS let_hoyo_sube: El hoyo de la izquierda: la flecha de arriba, encendida
;   0xa308..0xa30e  (6 bytes)
DATA_let_hoyo_sube:
	defb 001h,062h,05fh,001h,056h,000h	; a308

; ----------------------------------------------------------------------
; DATOS let_hoyo_baja: La de abajo
;   0xa30e..0xa314  (6 bytes)
DATA_let_hoyo_baja:
	defb 001h,054h,05fh,001h,064h,000h	; a30e

; ----------------------------------------------------------------------
; DATOS gomas_hinchadas: Los dos sprites de cada goma al golpearla: alto,
;   columna, dibujo y color
;   0xa314..0xa354  (64 bytes)
DATA_gomas_hinchadas:
	defb 062h,028h,064h,00fh	; a314
	defb 072h,028h,068h,00fh	; a318
	defb 062h,078h,06ch,00fh	; a31c
	defb 072h,078h,070h,00fh	; a320
	defb 03fh,090h,07ch,001h	; a324
	defb 0d1h,000h,000h,000h	; a328
	defb 047h,010h,078h,001h	; a32c
	defb 0d1h,000h,000h,000h	; a330
	defb 062h,028h,064h,00fh	; a334
	defb 072h,028h,068h,00fh	; a338
	defb 01fh,038h,078h,001h	; a33c
	defb 027h,040h,078h,001h	; a340
	defb 07ah,086h,074h,00fh	; a344
	defb 082h,078h,070h,00fh	; a348
	defb 072h,028h,064h,00fh	; a34c
	defb 082h,028h,068h,00fh	; a350

; ----------------------------------------------------------------------
; DATOS let_hueco: Una casilla vacia
;   0xa354..0xa357  (3 bytes)
DATA_let_hueco:
	defb 001h,000h,000h	; a354

; ----------------------------------------------------------------------
; DATOS let_pared_hoyo: La que cierra el hoyo de la derecha
;   0xa357..0xa35a  (3 bytes)
DATA_let_pared_hoyo:
	defb 001h,07ah,000h	; a357

; ----------------------------------------------------------------------
; DATOS grupos_diana: Los cinco grupos de dianas: casilla, cuantas, cada
;   cuantas casillas, donde y su dibujo
;   0xa35a..0xa37d  (35 bytes)
DATA_grupos_diana:
	defb 057h,002h,001h	; a35a
	defw 0d7a8h,0a37dh	; a35d  -> 0xd7a8 DATA_let_dos_dianas
	defw 00358h,0c920h	; a361
	defw 089dch,057a3h	; a365
	defw 00103h,0dc84h	; a369
	defw 0a381h,00357h	; a36d  -> DATA_let_tres_dianas 0x0357
	defw 07f01h,081dch	; a371
	defw 058a3h,02004h	; a375
	defw 0dee6h,0a386h	; a379  -> 0xdee6 DATA_let_cuatro_dianas

; ----------------------------------------------------------------------
; DATOS let_dos_dianas: Dos dianas en fila
;   0xa37d..0xa381  (4 bytes)
DATA_let_dos_dianas:
	defb 002h,057h,057h,000h	; a37d

; ----------------------------------------------------------------------
; DATOS let_tres_dianas: Tres
;   0xa381..0xa386  (5 bytes)
DATA_let_tres_dianas:
	defb 003h,057h,057h,057h,000h	; a381

; ----------------------------------------------------------------------
; DATOS let_cuatro_dianas: Cuatro en columna: esta y las tres que siguen
;   0xa386..0xa389  (3 bytes)
DATA_let_cuatro_dianas:
	defb 001h,058h,01fh	; a386

; ----------------------------------------------------------------------
; DATOS let_columna_dianas: Tres en columna
;   0xa389..0xa392  (9 bytes)
DATA_let_columna_dianas:
	defb 001h,058h,01fh,001h,058h,01fh,001h,058h,000h	; a389  .X..X..X.

; ----------------------------------------------------------------------
; DATOS valores_hoyo: Lo que vale el hoyo de la derecha, en miles
;   0xa392..0xa39a  (8 bytes)
DATA_valores_hoyo:
	defb 001h,002h,003h,005h,010h,020h,030h,050h	; a392  ..... 0P

; ----------------------------------------------------------------------
; DATOS let_score: El letrero SCORE y los tres ceros
;   0xa39a..0xa3c0  (38 bytes)
DATA_let_score:
	defb 009h,001h,014h,004h,010h,013h,006h,001h,055h,007h,017h,001h,001h,002h,004h,025h	; a39a  ........U......%
	defb 025h,025h,001h,019h,001h,001h,002h,004h,022h,022h,022h,001h,019h,007h,001h,001h	; a3aa  %%......""".....
	defb 001h,001h,001h,001h,001h,000h	; a3ba

; ----------------------------------------------------------------------
; DATOS let_extra: "EXTRA"
;   0xa3c0..0xa3c7  (7 bytes)
DATA_let_extra:
	defb 005h,006h,019h,015h,013h,002h,000h	; a3c0

; ----------------------------------------------------------------------
; DATOS let_mil: El marcador de la diana que sube
;   0xa3c7..0xa3d8  (17 bytes)
DATA_let_mil:
	defb 001h,00eh,020h,005h,05bh,01ch,025h,025h,025h,01bh,005h,05bh,023h,022h,022h,022h	; a3c7  .. .[.%%%..[#"""
	defb 000h	; a3d7

; ----------------------------------------------------------------------
; DATOS frutas_ini: Las tres ventanas: media fruta, cuantas faltan, por donde
;   va, que fruta, su tira y su sitio
;   0xa3d8..0xa3f0  (24 bytes)
DATA_frutas_ini:
	defb 000h,000h,000h,000h	; a3d8
	defw 0a408h,00407h	; a3dc  -> DATA_tiras 0x0407
	defw 00000h,00100h	; a3e0
	defw 0a40bh,0040ah	; a3e4
	defw 00000h,00200h	; a3e8
	defw 0a40eh,0040dh	; a3ec

; ----------------------------------------------------------------------
; DATOS let_frutas: Lo que se ve en cada ventana
;   0xa3f0..0xa408  (24 bytes)
DATA_let_frutas:
	defb 002h,069h,06ah,01eh,002h,06bh,06ch,000h	; a3f0  .ij..kl.
	defb 002h,06dh,06eh,01eh,002h,06fh,070h,000h	; a3f8  .mn..op.
	defb 002h,065h,066h,01eh,002h,067h,068h,000h	; a400  .ef..gh.

; ----------------------------------------------------------------------
; DATOS tiras: Las frutas de las tres ventanas: cuatro cada una, desde A408,
;   A40B y A40E. 0, campana; 1, cereza; 2, berenjena
;   0xa408..0xa412  (10 bytes)
DATA_tiras:
	defb 000h,002h,000h,001h,000h,001h,002h,001h,002h,000h	; a408  ..........

; ----------------------------------------------------------------------
; DATOS casillas_fruta: Las cuatro casillas de cada fruta
;   0xa412..0xa41e  (12 bytes)
DATA_casillas_fruta:
	defb 069h,06ah,06bh,06ch	; a412
	defb 06dh,06eh,06fh,070h	; a416
	defb 065h,066h,067h,068h	; a41a

; ----------------------------------------------------------------------
; DATOS colores_borde: El color del borde para cada ventana: verde, rojo y
;   amarillo
;   0xa41e..0xa421  (3 bytes)
DATA_colores_borde:
	defb 003h,008h,00ah	; a41e

; ----------------------------------------------------------------------
; DATOS sonidos_fruta: El sonido de cada fruta al pararse
;   0xa421..0xa424  (3 bytes)
DATA_sonidos_fruta:
	defb 008h,007h,015h	; a421

; ----------------------------------------------------------------------
; DATOS sonidos_mitad: Seis ruidos, y el de cada mitad de la mesa: boton,
;   goma, molinete, diana, premio y pasillo
;   0xa424..0xa430  (12 bytes)
DATA_sonidos_mitad:
	defb 010h,006h	; a424
	defb 006h,00ch	; a426
	defb 002h,01bh	; a428
	defb 012h,00dh	; a42a
	defb 01ah,00eh	; a42c
	defb 003h,00bh	; a42e

; ----------------------------------------------------------------------
; DATOS colores_titulo: Los colores de las letras del titulo, fila a fila:
;   siete, y el octavo es el primero de la tabla siguiente
;   0xa430..0xa437  (7 bytes)
DATA_colores_titulo:
	defb 030h,030h,030h,020h,020h,0c0h,0c0h	; a430

; ----------------------------------------------------------------------
; DATOS colores_rayas: Los de las rayas del titulo
;   0xa437..0xa43f  (8 bytes)
DATA_colores_rayas:
	defb 080h,090h,080h,080h,080h,060h,060h,060h	; a437  .....```

; ----------------------------------------------------------------------
; DATOS por_9: Donde empieza el nombre de cada nivel
;   0xa43f..0xa443  (4 bytes)
DATA_por_9:
	defb 000h,009h,012h,01bh	; a43f

; ----------------------------------------------------------------------
; DATOS let_novice: "NOVICE"
;   0xa443..0xa44c  (9 bytes)
DATA_let_novice:
	defb 007h,00fh,010h,017h,00ah,004h,006h,000h,000h	; a443  .........

; ----------------------------------------------------------------------
; DATOS let_average: "AVERAGE"
;   0xa44c..0xa455  (9 bytes)
DATA_let_average:
	defb 007h,002h,017h,006h,013h,002h,008h,006h,000h	; a44c  .........

; ----------------------------------------------------------------------
; DATOS let_expert: "EXPERT"
;   0xa455..0xa45e  (9 bytes)
DATA_let_expert:
	defb 007h,006h,019h,011h,006h,013h,015h,000h,000h	; a455  .........

; ----------------------------------------------------------------------
; DATOS let_pro: "PRO"
;   0xa45e..0xa466  (8 bytes)
DATA_let_pro:
	defb 006h,000h,011h,013h,010h,000h,000h,000h	; a45e  ........

; ----------------------------------------------------------------------
; DATOS colores_my: Los colores de la M y la V del GAME OVER: por donde y ocho
;   bytes
;   0xa466..0xa478  (18 bytes)
DATA_colores_my:
	defb 070h,0f4h,0f0h,0f4h,0f0h,0f4h,0f0h,0f4h,0f0h	; a466  p........
	defb 0b8h,0f4h,0f0h,0f4h,0f0h,0f4h,0f0h,0f4h,0f0h	; a46f  .........

; ----------------------------------------------------------------------
; DATOS sprites_mesa: Los 32 sprites, con su sitio en la mesa: alto (dos
;   bytes), columna, dibujo y color. El 16 y el 17 son la bola
;   0xa478..0xa518  (160 bytes)
DATA_sprites_mesa:
	defb 000h,01ch,045h,034h,003h	; a478
	defb 000h,0c3h,050h,028h,00fh	; a47d
	defb 001h,07ch,02ch,034h,003h	; a482
	defb 002h,036h,087h,040h,003h	; a487
	defb 000h,008h,08ah,044h,00fh	; a48c
	defb 002h,065h,093h,04ch,00eh	; a491
	defb 000h,052h,098h,014h,003h	; a496
	defb 000h,0b0h,01ah,010h,003h	; a49b
	defb 000h,0b0h,08eh,014h,003h	; a4a0
	defb 000h,0c0h,012h,010h,008h	; a4a5
	defb 000h,0c0h,096h,014h,008h	; a4aa
	defb 000h,0f1h,08fh,014h,00ah	; a4af
	defb 000h,0f9h,020h,018h,00ah	; a4b4
	defb 001h,097h,028h,01ch,003h	; a4b9
	defb 002h,0a0h,000h,000h,000h	; a4be
	defb 002h,0a0h,000h,000h,000h	; a4c3
	defb 000h,000h,000h,000h,00eh	; a4c8
	defb 000h,000h,000h,004h,00fh	; a4cd
	defb 002h,071h,0a7h,054h,00eh	; a4d2
	defb 002h,080h,0a7h,054h,00eh	; a4d7
	defb 002h,08fh,0a7h,054h,00eh	; a4dc
	defb 000h,033h,06ch,008h,001h	; a4e1
	defb 000h,04bh,02ch,008h,001h	; a4e6
	defb 000h,0d3h,02ch,008h,001h	; a4eb
	defb 000h,0d3h,074h,008h,001h	; a4f0
	defb 001h,06bh,064h,008h,001h	; a4f5
	defb 002h,01bh,04ch,008h,001h	; a4fa
	defb 002h,023h,024h,008h,001h	; a4ff
	defb 000h,02bh,095h,00ch,001h	; a504
	defb 000h,0a3h,052h,00ch,000h	; a509
	defb 002h,002h,010h,00ch,001h	; a50e
	defb 002h,003h,093h,00ch,001h	; a513

; ----------------------------------------------------------------------
; DATOS let_flechas_2: Las letras y flechas de la pantalla 2
;   0xa518..0xa538  (32 bytes)
DATA_let_flechas_2:
	defb 002h,05ah,051h,008h,002h,051h,055h,071h,001h,054h,010h,001h,054h,00eh,001h,052h	; a518  .ZQ..QUq.T..T..R
	defb 010h,001h,052h,030h,001h,053h,01fh,001h,056h,04dh,001h,054h,01fh,001h,053h,000h	; a528  ..R0.S..VM.T..S.

; ----------------------------------------------------------------------
; DATOS let_tejado: El tejado de la pantalla 1
;   0xa538..0xa54b  (19 bytes)
DATA_let_tejado:
	defb 002h,0ffh,0ffh,01eh,002h,0a4h,0ffh,01eh,002h,000h,0a5h,01eh,002h,0a0h,0a6h,01eh	; a538  ................
	defb 001h,0a1h,000h	; a548

; ----------------------------------------------------------------------
; DATOS let_carril: El carril
;   0xa54b..0xa557  (12 bytes)
DATA_let_carril:
	defb 001h,093h,01fh,001h,000h,01fh,001h,000h,01fh,001h,0b1h,000h	; a54b  ............

; ----------------------------------------------------------------------
; DATOS let_muelle: La cabeza del muelle
;   0xa557..0xa55b  (4 bytes)
DATA_let_muelle:
	defb 002h,077h,078h,000h	; a557

; ----------------------------------------------------------------------
; DATOS cifras: Las dos mitades de cada cifra; la 10 es el aspa, y la 11, nada
;   0xa55b..0xa573  (24 bytes)
DATA_cifras:
	defb 022h,025h	; a55b
	defb 023h,01ch	; a55d
	defb 01eh,01dh	; a55f
	defb 01fh,01dh	; a561
	defb 023h,020h	; a563
	defb 01fh,021h	; a565
	defb 022h,021h	; a567
	defb 023h,025h	; a569
	defb 022h,024h	; a56b
	defb 01fh,024h	; a56d
	defb 05ch,05bh	; a56f
	defb 05bh,05bh	; a571

; ----------------------------------------------------------------------
; DATOS let_edge: "CLOSE TO THE EDGE"
;   0xa573..0xa587  (20 bytes)
DATA_let_edge:
	defb 008h,004h,00dh,010h,014h,006h,000h,015h,010h,019h,008h,015h,009h,006h,000h,006h	; a573  ................
	defb 005h,008h,006h,000h	; a583

; ----------------------------------------------------------------------
; DATOS clave: Las casillas que dan premio, en el mapa de choques: casilla y
;   donde. Las de 9B1D (0xA5B4) y 9BA5 (0xA5E1) son la trampa contra las
;   copias
;   0xa587..0xa612  (139 bytes)
DATA_clave:
	defb 026h	; a587
	defw 0d688h	; a588
	defb 000h	; a58a
	defw 0d6dah	; a58b
	defb 000h	; a58d
	defw 0d6dch	; a58e
	defb 000h	; a590
	defw 0d6deh	; a591
	defb 027h	; a593
	defw 0d7aah	; a594
	defb 034h	; a596
	defw 0d7fah	; a597
	defb 035h	; a599
	defw 0d809h	; a59a
	defb 030h	; a59c
	defw 0d7fbh	; a59d
	defb 032h	; a59f
	defw 0d808h	; a5a0
	defb 031h	; a5a2
	defw 0d81bh	; a5a3
	defb 033h	; a5a5
	defw 0d828h	; a5a6
	defb 000h	; a5a8
	defw 0d839h	; a5a9
	defb 000h	; a5ab
	defw 0d83bh	; a5ac
	defb 000h	; a5ae
	defw 0d848h	; a5af
	defb 000h	; a5b1
	defw 0d84ah	; a5b2
	defb 0feh	; a5b4
	defw 09b1dh	; a5b5
	defb 028h	; a5b7
	defw 0d91ah	; a5b8
	defb 029h	; a5ba
	defw 0d929h	; a5bb
	defb 02ah	; a5bd
	defw 0d959h	; a5be
	defb 02bh	; a5c0
	defw 0d96ah	; a5c1
	defb 02ch	; a5c3
	defw 0da3bh	; a5c4
	defb 02dh	; a5c6
	defw 0da29h	; a5c7
	defb 037h	; a5c9
	defw 0d980h	; a5ca
	defb 038h	; a5cc
	defw 0d983h	; a5cd
	defb 036h	; a5cf
	defw 0da7ah	; a5d0
	defb 035h	; a5d2
	defw 0daa9h	; a5d3
	defb 030h	; a5d5
	defw 0da7bh	; a5d6
	defb 000h	; a5d8
	defw 0da99h	; a5d9
	defb 031h	; a5db
	defw 0da9bh	; a5dc
	defb 000h	; a5de
	defw 0daeah	; a5df
	defb 018h	; a5e1
	defw 09ba5h	; a5e2
	defb 000h	; a5e4
	defw 0dbe1h	; a5e5
	defb 000h	; a5e7
	defw 0dbe7h	; a5e8
	defb 000h	; a5ea
	defw 0dbe9h	; a5eb
	defb 02eh	; a5ed
	defw 0dcbch	; a5ee
	defb 000h	; a5f0
	defw 0de66h	; a5f1
	defb 000h	; a5f3
	defw 0dec8h	; a5f4
	defb 035h	; a5f6
	defw 0dfa9h	; a5f7
	defb 034h	; a5f9
	defw 0dfbah	; a5fa
	defb 030h	; a5fc
	defw 0dfbbh	; a5fd
	defb 000h	; a5ff
	defw 0dfd9h	; a600
	defb 031h	; a602
	defw 0dfdbh	; a603
	defb 000h	; a605
	defw 0dfeah	; a606
	defb 000h	; a608
	defw 0dff9h	; a609
	defb 000h	; a60b
	defw 0dffbh	; a60c
	defb 000h	; a60e
	defw 0e00ah	; a60f
	defb 0ffh	; a611

; ----------------------------------------------------------------------
; DATOS let_marcadores: PLAYER ONE, PLAYER TWO, HIGH SCORE, BONUS, BALLS y el
;   (C) HAL
;   0xa612..0xa64e  (60 bytes)
DATA_let_marcadores:
	defb 006h,011h,00dh,002h,01ah,006h,013h,01eh,003h,010h,00fh,006h,079h,006h,011h,00dh	; a612  ............y...
	defb 002h,01ah,006h,013h,01eh,003h,015h,018h,010h,079h,004h,009h,00ah,008h,009h,01eh	; a622  .........y......
	defb 005h,014h,004h,010h,013h,006h,07ah,005h,003h,010h,00fh,016h,014h,07bh,005h,003h	; a632  ......z......{..
	defb 002h,00dh,00dh,014h,07bh,005h,012h,001h,009h,002h,00dh,000h	; a642  ....{.......

; ======================================================================
; CODIGO 0xa64e..0xa6ad  (95 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL SONIDO =====
; Un solo sonido a la vez, para las tres voces. Es una lista de ordenes: 40-FF, nota (voz y numero); 00-1F, esperar esos cuadros (1F, los de EEB2); 2r v, el registro r del PSG; 30-32, sube o baja el volumen de una voz; 33, saltar; 34 y 35, llamar y volver; 36 y 37, repetir; 38, 3A y 3C, sube o baja el tono de una voz; 3D, el final.
; ----------------------------------------------------------------------
calla:
	xor a			;a64e
	ld (0eeb0h),a		;a64f   ; los cuadros que faltan
	ld (0eeb3h),a		;a652   ; cuanto dura el del muelle
	dec a			;a655   ; el ultimo, ninguno
	ld (0eeabh),a		;a656   ; el sonido que suena
	ld (0eeb1h),a		;a659   ; cualquier sonido puede entrar
	ret			;a65c
suena:		; El sonido A (negativo, ninguno), si no hay otro mas importante
	and a			;a65d
	ret m			;a65e
	ld e,a			;a65f
	ld a,(0e26eh)		;a660   ; FF en la demostracion
	ld b,a			;a663
	ld a,(0fcabh)		;a664   ; CAPS encendida?
	and b			;a667
	jr z,suena_ya		;a668   ; jugando, o sin CAPS
	ld e,000h		;a66a   ; demostracion con CAPS: silencio
suena_ya:
	ld a,e			;a66c
	cp 004h		;a66d   ; el del muelle?
	jr nz,suena_prioridad		;a66f
	ld a,c			;a671   ; cuanto dura
	ld (0eeb3h),a		;a672   ; cuanto dura el del muelle
suena_prioridad:
	ld c,e			;a675
	ld b,000h		;a676
	ld hl,0a6efh		;a678   ; su importancia: el numero menor manda
	add hl,bc			;a67b
	ld a,(0eeb1h)		;a67c   ; la importancia del que suena
	cp (hl)			;a67f
	ret c			;a680   ; suena otro mas importante
	ld a,(hl)			;a681   ; desde ahora, este
	ld (0eeb1h),a		;a682   ; la importancia del que suena
	cp 01eh		;a685   ; los menos importantes, de 30 en adelante, son los que duran: no vuelven a empezar si ya suenan
	jr c,suena_empieza		;a687
	ld a,(0eeabh)		;a689   ; es el mismo que ya suena?
	cp e			;a68c
	ret z			;a68d
suena_empieza:
	ld a,e			;a68e
	ld (0eeabh),a		;a68f   ; el sonido que suena
	add a,a			;a692
	ld c,a			;a693
	ld hl,0a6adh		;a694   ; donde empieza
	add hl,bc			;a697
	ld e,(hl)			;a698   ; su direccion
	inc hl			;a699
	ld d,(hl)			;a69a
	di			;a69b   ; la interrupcion no debe verlo a medias
	ld (0eeach),de		;a69c   ; por donde va el sonido
	ld hl,0eed2h		;a6a0   ; la pila de las repeticiones
	ld (0eeaeh),hl		;a6a3   ; la pila del sonido
	ld a,001h		;a6a6   ; en el cuadro que viene
	ld (0eeb0h),a		;a6a8   ; los cuadros que faltan
	ei			;a6ab
	ret			;a6ac

; ----------------------------------------------------------------------
; DATOS t_sonidos: Los 33 sonidos
;   0xa6ad..0xa6ef  (66 bytes)
DATA_t_sonidos:
	defw 0a984h,0a99bh,0a8cbh,0a8efh,0a902h,0a958h,0a985h,0a9d4h	; a6ad
	defw 0a9e4h,0a9f4h,0aa25h,0aa32h,0aa53h,0aaaeh,0aab2h,0aab6h	; a6bd
	defw 0aacfh,0aaf4h,0ab19h,0ab64h,0aba0h,0abb3h,0abc6h,0abd4h	; a6cd
	defw 0ac11h,0abe2h,0ac39h,0ac67h,0ac9dh,0acc0h,0acfbh,0a984h	; a6dd
	defw 0ad38h	; a6ed  -> DATA_snd_game_over

; ----------------------------------------------------------------------
; DATOS t_importancia: Lo que manda cada uno: el numero menor, mas
;   0xa6ef..0xa710  (33 bytes)
DATA_t_importancia:
	defb 005h,00ah,01eh,014h,005h,005h,019h,00ah,00ah,005h,023h	; a6ef  ..........#
	defb 014h,00fh,00fh,00fh,028h,019h,005h,014h,014h,014h,00ah	; a6fa  ....(......
	defb 00ah,00ah,005h,005h,014h,01eh,00fh,014h,005h,01eh,005h	; a705  ...........

; ======================================================================
; CODIGO 0xa710..0xa84b  (315 bytes)
; ======================================================================


toca:		; Desde la interrupcion
	ld hl,0eeb0h		;a710   ; los cuadros que faltan
	ld a,(hl)			;a713   ; suena algo?
	and a			;a714
	jr nz,toca_espera		;a715
	ld a,0ffh		;a717   ; nada: puede entrar cualquiera
	ld (0eeb1h),a		;a719   ; la importancia del que suena
	ld (0eeabh),a		;a71c   ; el sonido que suena
	ret			;a71f
toca_espera:
	dec (hl)			;a720   ; un cuadro menos
	ret nz			;a721
	ld hl,(0eeach)		;a722   ; por donde va
	ld ix,(0eeaeh)		;a725   ; su pila
toca_orden:
	ld a,(hl)			;a729
	and 0c0h		;a72a   ; 40 o mas: una nota
	jr z,toca_no_nota		;a72c
	rlca			;a72e   ; la voz
	rlca			;a72f
	dec a			;a730
	add a,a			;a731   ; sus dos registros
	push af			;a732
	ld a,(hl)			;a733
	and 03fh		;a734   ; la nota
	add a,a			;a736   ; dos bytes por nota
	exx			;a737
	ld b,000h		;a738
	ld c,a			;a73a
	ld hl,0a84bh		;a73b   ; su periodo
	add hl,bc			;a73e
	ld e,(hl)			;a73f
	pop af			;a740
	call 00093h		;a741   ; BIOS WRTPSG - Writes data to PSG-register | el byte bajo
	inc a			;a744
	inc hl			;a745
	ld e,(hl)			;a746
	call 00093h		;a747   ; BIOS WRTPSG - Writes data to PSG-register | y el alto
	exx			;a74a
	inc hl			;a74b
	jr toca_orden		;a74c
toca_no_nota:
	ld a,(hl)			;a74e
	and 020h		;a74f   ; 20 a 3F?
	jr nz,toca_registro		;a751
	ld a,(hl)			;a753
	cp 01fh		;a754   ; 1F: lo que diga EEB2
	jr nz,toca_pausa		;a756
	ld a,(0eeb2h)		;a758   ; la duracion que ponen otros
toca_pausa:
	ld (0eeb0h),a		;a75b   ; los cuadros de espera
	inc hl			;a75e
	ld (0eeach),hl		;a75f   ; por donde va el sonido
	ld (0eeaeh),ix		;a762   ; la pila del sonido
	ld hl,0eeb3h		;a766   ; dura un numero contado de ordenes?
	ld a,(hl)			;a769
	and a			;a76a   ; 0: no cuenta
	ret z			;a76b
	dec (hl)			;a76c
	ret nz			;a76d   ; se acabo
	xor a			;a76e
	ld (0eeb0h),a		;a76f   ; los cuadros que faltan
	ret			;a772
toca_registro:
	ld a,(hl)			;a773
	bit 4,a		;a774
	jr nz,toca_final_quiza		;a776
	and 00fh		;a778   ; 2r: el registro r
	inc hl			;a77a
	ld e,(hl)			;a77b
	call 00093h		;a77c   ; BIOS WRTPSG - Writes data to PSG-register
	inc hl			;a77f
	jr toca_orden		;a780
toca_final_quiza:
	cp 03dh		;a782
	jr nz,toca_salta_quiza		;a784   ; el final
	ld e,0bfh		;a786   ; las tres voces, cerradas
	ld a,007h		;a788
	call 00093h		;a78a   ; BIOS WRTPSG - Writes data to PSG-register
	xor a			;a78d
	jr toca_pausa		;a78e
toca_salta_quiza:
	cp 033h		;a790
	jr nz,toca_llama_quiza		;a792
	inc hl			;a794   ; sigue en otra parte
	ld e,(hl)			;a795   ; la direccion
	inc hl			;a796
	ld d,(hl)			;a797
	ex de,hl			;a798
	jr toca_orden		;a799
toca_llama_quiza:
	cp 034h		;a79b
	jr nz,toca_vuelve_quiza		;a79d
	inc hl			;a79f   ; la direccion
	ld e,(hl)			;a7a0   ; a donde va
	inc hl			;a7a1
	ld d,(hl)			;a7a2
	inc hl			;a7a3
	ld (ix-001h),h		;a7a4   ; guarda por donde iba
	ld (ix-002h),l		;a7a7
	dec ix		;a7aa   ; dos bytes de pila
	dec ix		;a7ac
	ex de,hl			;a7ae
	jp toca_orden		;a7af
toca_vuelve_quiza:
	cp 035h		;a7b2
	jr nz,toca_repite_quiza		;a7b4
	inc ix		;a7b6   ; por donde iba
	inc ix		;a7b8
	ld h,(ix-001h)		;a7ba   ; por donde iba
	ld l,(ix-002h)		;a7bd
	jp toca_orden		;a7c0
toca_repite_quiza:
	cp 036h		;a7c3
	jr nz,toca_otra_vez_quiza		;a7c5
	inc hl			;a7c7
	ld a,(hl)			;a7c8   ; cuantas veces
	cp 01fh		;a7c9
	jr nz,toca_repite		;a7cb
	ld a,(0eeb2h)		;a7cd   ; las que diga EEB2
toca_repite:
	inc hl			;a7d0
	ld (ix-001h),h		;a7d1   ; donde vuelve
	ld (ix-002h),l		;a7d4
	ld (ix-003h),a		;a7d7   ; y cuantas quedan
	dec ix		;a7da   ; tres bytes de pila
	dec ix		;a7dc
	dec ix		;a7de
	jp toca_orden		;a7e0
toca_otra_vez_quiza:
	cp 037h		;a7e3
	jr nz,toca_volumen_quiza		;a7e5
	dec (ix+000h)		;a7e7   ; una menos
	jr z,toca_repetido		;a7ea
	ld l,(ix+001h)		;a7ec   ; desde el principio
	ld h,(ix+002h)		;a7ef
	jp toca_orden		;a7f2
toca_repetido:
	inc ix		;a7f5   ; ya: tres bytes fuera de la pila
	inc ix		;a7f7
	inc ix		;a7f9   ; y la orden siguiente
	inc hl			;a7fb
	jp toca_orden		;a7fc
toca_volumen_quiza:
	bit 3,a		;a7ff
	jr nz,toca_tono		;a801
	and 003h		;a803
	add a,008h		;a805   ; los registros 8, 9 y 10
	push af			;a807
	call 00096h		;a808   ; BIOS RDPSG - Reads value from PSG-register | lo que tiene
	and 01fh		;a80b
	inc hl			;a80d
	add a,(hl)			;a80e   ; mas o menos
	jp p,toca_volumen		;a80f
	xor a			;a812   ; cero como poco
toca_volumen:
	cp 011h		;a813
	jr c,toca_volumen_pon		;a815
	ld a,010h		;a817   ; 16 es la envolvente
toca_volumen_pon:
	ld e,a			;a819
	pop af			;a81a
	call 00093h		;a81b   ; BIOS WRTPSG - Writes data to PSG-register
	inc hl			;a81e
	jp toca_orden		;a81f
toca_tono:
	and 006h		;a822   ; la voz
	ld c,a			;a824
	call 00096h		;a825   ; BIOS RDPSG - Reads value from PSG-register | su periodo
	ld e,a			;a828
	ld a,c			;a829
	inc a			;a82a
	call 00096h		;a82b   ; BIOS RDPSG - Reads value from PSG-register
	ld d,a			;a82e
	inc hl			;a82f
	push hl			;a830
	ld a,(hl)			;a831   ; con signo
	ld h,000h		;a832
	and a			;a834   ; con su signo
	jp p,toca_tono_suma		;a835
	dec h			;a838
toca_tono_suma:
	ld l,a			;a839
	add hl,de			;a83a   ; el nuevo periodo
	ex de,hl			;a83b
	pop hl			;a83c
	ld a,c			;a83d
	call 00093h		;a83e   ; BIOS WRTPSG - Writes data to PSG-register | el byte bajo
	ld a,c			;a841
	inc a			;a842
	ld e,d			;a843
	call 00093h		;a844   ; BIOS WRTPSG - Writes data to PSG-register | y el alto
	inc hl			;a847
	jp toca_orden		;a848

; ----------------------------------------------------------------------
; DATOS t_notas: El periodo de cada nota: 64 palabras. La 0 y las ultimas son
;   mudas
;   0xa84b..0xa8cb  (128 bytes)
DATA_t_notas:
	defw 00035h,007e2h,005f3h,00973h,0054dh,00501h,004b9h,00475h	; a84b
	defw 00435h,003f1h,003c0h,0038ah,00357h,00327h,002f9h,002cfh	; a85b
	defw 002a6h,00280h,0025ch,0023ah,0021ah,001f8h,001e0h,001c5h	; a86b
	defw 001abh,00193h,0017ch,00167h,00153h,00140h,0012eh,0011dh	; a87b
	defw 0010dh,000fch,000f0h,000e2h,000d5h,000c9h,000beh,000b3h	; a88b
	defw 000a9h,000a0h,00097h,0008eh,00086h,0007eh,00078h,00071h	; a89b
	defw 0006ah,00064h,0005fh,00059h,00054h,00050h,0004bh,00047h	; a8ab
	defw 00043h,0003fh,0003ch,00038h,00000h,00000h,00000h,00000h	; a8bb

; ----------------------------------------------------------------------
; DATOS snd_molinete_1: Sonido 2. Un molinete, en las pantallas 1 y 2
;   0xa8cb..0xa8ef  (36 bytes)
DATA_snd_molinete_1:
	defb 027h,0bch,028h,010h,029h,010h,02ch,010h,06ch,0a8h,02dh,000h,01fh,06eh,0afh,02dh	; a8cb  '.(.).,.l.-..n.-
	defb 000h,01fh,06ah,0a7h,02dh,000h,01fh,06fh,0ach,02dh,000h,01fh,067h,0aah,02dh,000h	; a8db  ..j.-..o.-..g.-.
	defb 01fh,033h,0d3h,0a8h	; a8eb

; ----------------------------------------------------------------------
; DATOS snd_pasillo_1: Sonido 3. Un pasillo, en la 1 y la 2
;   0xa8ef..0xa902  (19 bytes)
DATA_snd_pasillo_1:
	defb 034h,031h,0adh,09bh,057h,004h,09ch,058h,004h,09ch,059h,004h,09dh,05ah,004h,09eh	; a8ef  41..W..X..Y..Z..
	defb 05bh,004h,03dh	; a8ff

; ----------------------------------------------------------------------
; DATOS snd_muelle: Sonido 4. El muelle; dura segun la fuerza
;   0xa902..0xa958  (86 bytes)
DATA_snd_muelle:
	defb 027h,0b8h,028h,010h,029h,010h,02ah,010h,02ch,040h,05dh,099h,0d6h,02dh,000h,002h	; a902  '.(.).*.,@]..-..
	defb 05eh,09ah,0d7h,02dh,000h,002h,05fh,09ch,0d8h,02dh,000h,002h,060h,09ch,0d9h,02dh	; a912  ^..-.._..-..`..-
	defb 000h,002h,061h,09eh,0dah,02dh,000h,002h,062h,09eh,0dbh,02dh,000h,002h,063h,0a0h	; a922  ..a..-..b..-..c.
	defb 0dch,02dh,000h,002h,064h,0a0h,0ddh,02dh,000h,002h,065h,0a2h,0deh,02dh,000h,002h	; a932  .-..d..-..e..-..
	defb 066h,0a2h,0dfh,02dh,000h,002h,067h,0a4h,0e0h,02dh,000h,002h,068h,0a4h,0e1h,02dh	; a942  f..-..g..-..h..-
	defb 000h,002h,069h,0a6h,0e2h,000h	; a952

; ----------------------------------------------------------------------
; DATOS snd_campanas: Sonido 5. Tres campanas
;   0xa958..0xa984  (44 bytes)
DATA_snd_campanas:
	defb 027h,0b8h,028h,00fh,029h,00ch,02ah,00dh,05eh,0a2h,0c6h,006h,062h,099h,0cdh,006h	; a958  '.(.).*.^...b...
	defb 05eh,096h,0d2h,006h,065h,09eh,0d6h,006h,07fh,0bfh,0d9h,006h,065h,09eh,0e2h,006h	; a968  ^...e.......e...
	defb 067h,0a0h,0e3h,00ch,063h,0a0h,0dch,006h,069h,0a1h,0e6h,018h	; a978  g...c...i...

; ----------------------------------------------------------------------
; DATOS snd_silencio: Sonido 0. Nada
;   0xa984..0xa985  (1 bytes)
DATA_snd_silencio:
	defb 03dh	; a984

; ----------------------------------------------------------------------
; DATOS snd_golpe: Sonido 6. Una goma en la 1 y la 2, y un boton en la 3 y la
;   4
;   0xa985..0xa99b  (22 bytes)
DATA_snd_golpe:
	defb 034h,031h,0adh,051h,08eh,001h,050h,08dh,001h,04fh,08ch,001h,04dh,08ah,001h,04bh	; a985  41.Q..P..O..M..K
	defb 087h,001h,049h,086h,001h,03dh	; a995

; ----------------------------------------------------------------------
; DATOS snd_lanza: Sonido 1. La bola sale de donde estaba retenida
;   0xa99b..0xa9d4  (57 bytes)
DATA_snd_lanza:
	defb 027h,0b8h,028h,00fh,029h,00fh,02ah,00fh,07eh,09ch,0feh,03ch,002h,002h,07ch,09dh	; a99b  '.(.).*.~..<..|.
	defb 0fch,03ch,002h,002h,078h,09eh,0f8h,03ch,002h,002h,073h,09dh,0f3h,03ch,002h,002h	; a9ab  .<..x..<..s..<..
	defb 06ch,09ch,0ech,03ch,002h,002h,06ah,0a7h,0eah,03ch,002h,002h,068h,0a5h,0e8h,03ch	; a9bb  l..<..j..<..h..<
	defb 002h,002h,066h,0a3h,066h,03ch,002h,002h,03dh	; a9cb  ..f.f<..=

; ----------------------------------------------------------------------
; DATOS snd_cereza: Sonido 7. Se para en cereza
;   0xa9d4..0xa9e4  (16 bytes)
DATA_snd_cereza:
	defb 034h,031h,0adh,06ah,0a7h,003h,06dh,0aah,003h,06ch,0a8h,003h,06fh,0ach,003h,03dh	; a9d4  41.j..m..l..o..=

; ----------------------------------------------------------------------
; DATOS snd_campana: Sonido 8. Se para en campana
;   0xa9e4..0xa9f4  (16 bytes)
DATA_snd_campana:
	defb 034h,031h,0adh,060h,09ch,003h,05eh,09bh,003h,05bh,097h,003h,056h,092h,003h,03dh	; a9e4  41.`..^..[..V..=

; ----------------------------------------------------------------------
; DATOS snd_cerezas: Sonido 9. Tres cerezas
;   0xa9f4..0xaa25  (49 bytes)
DATA_snd_cerezas:
	defb 027h,0b8h,028h,00ch,029h,00dh,02ah,00eh,05eh,09bh,0d7h,005h,05eh,099h,0d7h,005h	; a9f4  '.(.).*.^...^...
	defb 07fh,09bh,0e3h,005h,05eh,09ch,0e2h,005h,07fh,09eh,0e0h,005h,05eh,0a2h,0deh,005h	; aa04  ....^.......^...
	defb 067h,0a4h,0e0h,005h,069h,0a2h,0deh,005h,067h,0a4h,0dbh,005h,065h,0ach,0ddh,00fh	; aa14  g...i...g...e...
	defb 03dh	; aa24

; ----------------------------------------------------------------------
; DATOS snd_flipper: Sonido 10. Un flipper
;   0xaa25..0xaa32  (13 bytes)
DATA_snd_flipper:
	defb 027h,0beh,028h,00fh,058h,001h,05ah,001h,058h,001h,05ch,001h,03dh	; aa25  '.(.X.Z.X.\.=

; ----------------------------------------------------------------------
; DATOS snd_pasillo_2: Sonido 11. Un pasillo, en la 3 y la 4
;   0xaa32..0xaa53  (33 bytes)
DATA_snd_pasillo_2:
	defb 027h,0b8h,028h,00fh,029h,00ah,02ah,00eh,053h,08ch,0d3h,03ch,004h,002h,059h,094h	; aa32  '.(.).*.S..<..Y.
	defb 0d9h,03ch,004h,002h,061h,09ah,0e1h,03ch,004h,002h,067h,0a0h,0e7h,03ch,004h,002h	; aa42  .<..a..<..g..<..
	defb 03dh	; aa52

; ----------------------------------------------------------------------
; DATOS snd_goma_2: Sonido 12. Una goma, en la 3 y la 4
;   0xaa53..0xaaae  (91 bytes)
DATA_snd_goma_2:
	defb 05ah,027h,0b8h,0a0h,0e0h,03ch,004h,028h,00dh,029h,009h,02ah,009h,034h,0a3h,0aah	; aa53  Z'...<.(.).*.4..
	defb 028h,00dh,029h,00ah,02ah,00ah,034h,0a3h,0aah,028h,00dh,029h,00bh,02ah,00bh,034h	; aa63  (.).*.4..(.).*.4
	defb 0a3h,0aah,028h,00dh,029h,00ch,02ah,00ch,034h,0a3h,0aah,028h,00dh,029h,00dh,02ah	; aa73  ..(.).*.4..(.).*
	defb 00dh,034h,0a3h,0aah,028h,00dh,029h,00eh,02ah,00eh,034h,0a3h,0aah,028h,00dh,029h	; aa83  .4..(.).*.4..(.)
	defb 00fh,02ah,00fh,034h,0a3h,0aah,028h,00dh,029h,00fh,02ah,00fh,034h,0a3h,0aah,03dh	; aa93  .*.4..(.).*.4..=
	defb 036h,005h,030h,0feh,031h,0feh,032h,0feh,001h,037h,035h	; aaa3  6.0.1.2..75

; ----------------------------------------------------------------------
; DATOS snd_diana_2: Sonido 13. Una diana, en la 3 y la 4
;   0xaaae..0xaab2  (4 bytes)
DATA_snd_diana_2:
	defb 05ch,033h,054h,0aah	; aaae

; ----------------------------------------------------------------------
; DATOS snd_premio_2: Sonido 14. Los premios, en la 3 y la 4
;   0xaab2..0xaab6  (4 bytes)
DATA_snd_premio_2:
	defb 055h,033h,054h,0aah	; aab2

; ----------------------------------------------------------------------
; DATOS snd_aviso: Sonido 15. El aviso del canal de la izquierda
;   0xaab6..0xaacf  (25 bytes)
DATA_snd_aviso:
	defb 027h,0bch,028h,00ch,029h,00bh,04bh,08bh,03ah,008h,004h,07fh,0bfh,004h,04ah,08ah	; aab6  '.(.).K.:.....J.
	defb 03ah,008h,004h,07fh,0bfh,004h,033h,0b6h,0aah	; aac6  :.....3..

; ----------------------------------------------------------------------
; DATOS snd_boton_1: Sonido 16. Un boton, en la 1 y la 2
;   0xaacf..0xaaf4  (37 bytes)
DATA_snd_boton_1:
	defb 027h,0b8h,028h,00fh,029h,00dh,02ah,00dh,07dh,0a2h,0c4h,001h,07ah,0a0h,0d6h,001h	; aacf  '.(.).*.}...z...
	defb 074h,09eh,0dch,001h,07ah,09ch,0e2h,001h,064h,09dh,0e8h,001h,066h,09fh,0eeh,001h	; aadf  t...z...d...f...
	defb 068h,0a1h,0f4h,001h,03dh	; aaef

; ----------------------------------------------------------------------
; DATOS snd_cuatro_dianas: Sonido 17. Las cuatro dianas de la pantalla 4
;   0xaaf4..0xab19  (37 bytes)
DATA_snd_cuatro_dianas:
	defb 027h,0bch,028h,00fh,029h,00fh,05eh,09eh,03ah,004h,008h,059h,099h,03ah,004h,008h	; aaf4  '.(.).^.:..Y.:..
	defb 060h,0a0h,03ah,004h,008h,05dh,09dh,03ah,004h,008h,059h,099h,03ah,004h,008h,05eh	; ab04  `.:..].:..Y.:..^
	defb 09eh,03ah,004h,008h,03dh	; ab14

; ----------------------------------------------------------------------
; DATOS snd_diana_1: Sonido 18. Una diana, en la 1 y la 2
;   0xab19..0xab64  (75 bytes)
DATA_snd_diana_1:
	defb 027h,0bch,028h,00fh,029h,00fh,02ch,006h,06bh,0abh,03ah,001h,001h,06fh,0afh,03ah	; ab19  '.(.).,.k.:..o.:
	defb 001h,001h,072h,0b2h,03ah,001h,001h,074h,0b4h,03ah,001h,001h,070h,0b0h,03ah,001h	; ab29  ..r.:..t.:..p.:.
	defb 001h,06dh,0adh,03ah,001h,001h,06fh,0afh,03ah,001h,001h,072h,0b2h,03ah,001h,001h	; ab39  .m.:..o.:..r.:..
	defb 070h,0b0h,03ah,001h,001h,079h,0b9h,03ah,001h,001h,07bh,0bbh,03ah,001h,001h,028h	; ab49  p.:..y.:..{.:..(
	defb 010h,029h,010h,040h,080h,03ah,001h,02dh,000h,010h,03dh	; ab59  .).@.:.-..=

; ----------------------------------------------------------------------
; DATOS snd_abre_puerta: Sonido 19. Una anilla que abre la puerta
;   0xab64..0xaba0  (60 bytes)
DATA_snd_abre_puerta:
	defb 034h,031h,0adh,05fh,09fh,03ah,004h,002h,07fh,0bfh,002h,05fh,09fh,03ah,004h,001h	; ab64  41._.:....._.:..
	defb 061h,0a1h,03ah,004h,001h,063h,0a3h,03ah,004h,001h,064h,0a4h,03ah,004h,001h,066h	; ab74  a.:..c.:..d.:..f
	defb 0a6h,03ah,004h,001h,068h,0a8h,03ah,004h,001h,069h,0a9h,03ah,004h,001h,06bh,0abh	; ab84  .:..h.:..i.:..k.
	defb 03ah,004h,001h,07fh,0bfh,002h,06bh,0abh,03ah,004h,002h,03dh	; ab94  :.....k.:..=

; ----------------------------------------------------------------------
; DATOS snd_anilla: Sonido 20. Una anilla con la puerta ya abierta
;   0xaba0..0xabb3  (19 bytes)
DATA_snd_anilla:
	defb 034h,031h,0adh,065h,0a0h,002h,066h,0a1h,002h,065h,0a0h,002h,064h,09fh,002h,065h	; aba0  41.e..f..e..d..e
	defb 0a0h,002h,03dh	; abb0

; ----------------------------------------------------------------------
; DATOS snd_berenjena: Sonido 21. Se para en berenjena
;   0xabb3..0xabc6  (19 bytes)
DATA_snd_berenjena:
	defb 034h,031h,0adh,093h,04ch,005h,0bfh,07fh,001h,095h,04eh,005h,0bfh,07fh,001h,096h	; abb3  41..L.....N.....
	defb 04fh,005h,03dh	; abc3

; ----------------------------------------------------------------------
; DATOS snd_canal: Sonido 22. La bola sube por el canal de la izquierda
;   0xabc6..0xabd4  (14 bytes)
DATA_snd_canal:
	defb 034h,031h,0adh,075h,0b3h,036h,050h,038h,0ffh,03ah,0ffh,001h,037h,03dh	; abc6  41.u.6P8.:..7=

; ----------------------------------------------------------------------
; DATOS snd_curva: Sonido 23. La bola baja por la curva de la pantalla 2
;   0xabd4..0xabe2  (14 bytes)
DATA_snd_curva:
	defb 034h,031h,0adh,075h,0b3h,036h,050h,038h,001h,03ah,001h,001h,037h,03dh	; abd4  41.u.6P8.:..7=

; ----------------------------------------------------------------------
; DATOS snd_berenjenas: Sonido 25. Tres berenjenas
;   0xabe2..0xac11  (47 bytes)
DATA_snd_berenjenas:
	defb 027h,0b8h,028h,00fh,029h,00dh,02ah,00eh,045h,082h,0c1h,036h,004h,038h,0c0h,03ah	; abe2  '.(.).*.E..6.8.:
	defb 0c0h,03ch,0c0h,001h,037h,008h,036h,018h,038h,001h,03ah,001h,03ch,001h,001h,037h	; abf2  .<..7.6.8.:.<..7
	defb 042h,081h,0c3h,036h,004h,038h,0e0h,03ah,0e0h,03ch,0e0h,001h,037h,004h,03dh	; ac02  B..6.8.:.<..7.=

; ----------------------------------------------------------------------
; DATOS snd_tira_abajo: Sonido 24. El paso tira la bola hacia abajo
;   0xac11..0xac39  (40 bytes)
DATA_snd_tira_abajo:
	defb 034h,031h,0adh,04ah,086h,036h,004h,038h,0c0h,03ah,0c0h,001h,037h,07fh,0bfh,008h	; ac11  41.J.6.8.:..7...
	defb 04ch,088h,036h,004h,038h,020h,03ah,020h,001h,037h,07fh,0bfh,008h,04ah,086h,036h	; ac21  L.6.8 : .7...J.6
	defb 004h,038h,020h,03ah,020h,001h,037h,03dh	; ac31  .8 : .7=

; ----------------------------------------------------------------------
; DATOS snd_premio_1: Sonido 26. Los premios, en la 1 y la 2
;   0xac39..0xac67  (46 bytes)
DATA_snd_premio_1:
	defb 034h,031h,0adh,065h,0a1h,002h,061h,09dh,002h,05dh,09ah,002h,05ah,097h,002h,057h	; ac39  41.e..a..]..Z..W
	defb 094h,002h,054h,090h,002h,050h,08dh,002h,04dh,089h,002h,04eh,08bh,002h,050h,08dh	; ac49  ..T..P..M..N..P.
	defb 002h,051h,08eh,002h,036h,002h,052h,08fh,004h,051h,08eh,004h,037h,03dh	; ac59  .Q..6.R..Q..7=

; ----------------------------------------------------------------------
; DATOS snd_molinete_2: Sonido 27. Un molinete, en la 3 y la 4
;   0xac67..0xac9d  (54 bytes)
DATA_snd_molinete_2:
	defb 027h,0b8h,06dh,0adh,0ddh,03ah,002h,034h,08ch,0ach,071h,0b1h,0e1h,03ah,002h,034h	; ac67  '.m..:.4..q..:.4
	defb 08ch,0ach,074h,0b4h,0e5h,03ah,002h,034h,08ch,0ach,078h,0b8h,0e8h,03ah,002h,034h	; ac77  ..t..:.4..x..:.4
	defb 08ch,0ach,033h,067h,0ach,028h,00fh,029h,00dh,02ah,00eh,036h,01fh,030h,0ffh,031h	; ac87  ..3g.(.).*.6.0.1
	defb 0ffh,032h,0ffh,001h,037h,035h	; ac97

; ----------------------------------------------------------------------
; DATOS snd_gira_fruta: Sonido 28. Las frutas girando
;   0xac9d..0xacc0  (35 bytes)
DATA_snd_gira_fruta:
	defb 034h,031h,0adh,028h,00fh,029h,00dh,05ch,099h,004h,061h,09eh,002h,07fh,0bfh,002h	; ac9d  41.(.).\..a.....
	defb 06ch,0a8h,002h,05ch,09eh,004h,028h,00ah,02ah,009h,067h,0a3h,004h,068h,0a5h,004h	; acad  l..\..(.*.g..h..
	defb 033h,0b7h,0ach	; acbd

; ----------------------------------------------------------------------
; DATOS snd_bono: Sonido 29. La cuenta del bono
;   0xacc0..0xacfb  (59 bytes)
DATA_snd_bono:
	defb 027h,0b8h,028h,00fh,029h,00fh,02ah,00dh,061h,0a1h,0c5h,03ah,004h,01fh,06ch,0ach	; acc0  '.(.).*.a..:..l.
	defb 0d1h,03ah,004h,01fh,067h,0a7h,0d5h,03ah,004h,01fh,061h,0a1h,0ddh,03ah,004h,01fh	; acd0  .:..g..:..a..:..
	defb 065h,0a5h,0e1h,03ah,004h,01fh,06dh,0adh,0ddh,03ah,004h,01fh,067h,0a7h,0d5h,03ah	; ace0  e..:..m..:..g..:
	defb 004h,01fh,05dh,09dh,0d1h,03ah,004h,01fh,033h,0c0h,0ach	; acf0  ..]..:..3..

; ----------------------------------------------------------------------
; DATOS snd_bola_mas: Sonido 30. Una bola mas
;   0xacfb..0xad31  (54 bytes)
DATA_snd_bola_mas:
	defb 027h,0b8h,028h,010h,029h,010h,02ah,010h,02ch,014h,06eh,0a5h,0deh,02dh,000h,00ah	; acfb  '.(.).*.,.n..-..
	defb 06ah,096h,0deh,02dh,000h,005h,0d9h,005h,071h,0aah,0e2h,02dh,000h,00ah,073h,0aah	; ad0b  j..-....q..-..s.
	defb 0e3h,02dh,000h,00fh,0ffh,02dh,000h,005h,0e3h,02dh,000h,00ah,02ch,060h,075h,0b2h	; ad1b  .-...-...-..,`u.
	defb 0e2h,02dh,000h,01eh,014h,03dh	; ad2b

; ----------------------------------------------------------------------
; DATOS snd_tonos: Lo que llaman casi todos al empezar: las tres voces con
;   tono, y los volumenes
;   0xad31..0xad38  (7 bytes)
DATA_snd_tonos:
	defb 027h,0bch,028h,00fh,029h,00dh,035h	; ad31

; ----------------------------------------------------------------------
; DATOS snd_game_over: Sonido 32. Fin de la partida
;   0xad38..0xad78  (64 bytes)
DATA_snd_game_over:
	defb 027h,0b8h,028h,010h,029h,010h,02ah,010h,02ch,010h,055h,091h,0c5h,02dh,000h,008h	; ad38  '.(.).*.,.U..-..
	defb 059h,095h,02dh,000h,008h,05ch,099h,02dh,000h,008h,061h,09dh,0d1h,02dh,000h,008h	; ad48  Y.-..\.-..a..-..
	defb 065h,0a1h,02dh,000h,008h,068h,0a5h,02dh,000h,008h,074h,0a5h,0e1h,02dh,000h,008h	; ad58  e.-..h.-..t..-..
	defb 075h,0a6h,0e2h,02dh,000h,008h,02ch,030h,076h,0a7h,0e3h,02dh,000h,014h,014h,03dh	; ad68  u..-..,0v..-...=

; ----------------------------------------------------------------------
; DATOS dib_02: Largo, destino y dibujos: casillas 02 a 32, las letras, las
;   cifras del marcador y las casillas del flipper izquierdo
;   0xad78..0xaf04  (396 bytes)

; ----------------------------------------------------------------------
; ===== LOS DIBUJOS =====
; ----------------------------------------------------------------------
DATA_dib_02:
	defw 00188h,0ce67h	; ad78
	defb 038h,074h,0e2h,0e2h,0feh,0e2h,0f2h,000h	; ad7c  8t......
	defb 0fch,0e2h,0e2h,0fch,0e2h,0e2h,0fch,000h	; ad84  ........
	defb 03ch,072h,0e0h,0e0h,0e2h,072h,03ch,000h	; ad8c  <r...r<.
	defb 0fch,0e2h,0e2h,0e2h,0e2h,0e2h,0fch,000h	; ad94  ........
	defb 0feh,0e0h,0e0h,0fch,0e0h,0e0h,0feh,000h	; ad9c  ........
	defb 00fh,007h,00fh,01dh,038h,070h,0e0h,040h	; ada4  ....8p.@
	defb 03ch,072h,0e0h,0eeh,0e2h,072h,03ch,000h	; adac  <r...r<.
	defb 0f2h,0e2h,0e2h,0feh,0e2h,0e2h,0f2h,000h	; adb4  ........
	defb 07ch,038h,038h,038h,038h,038h,07ch,000h	; adbc  |88888|.
	defb 0ffh,0ffh,0ffh,0ffh,0fch,0f0h,0c0h,000h	; adc4  ........
	defb 0fch,0f0h,0c0h,000h,000h,000h,000h,000h	; adcc  ........
	defb 0f0h,0e0h,0e0h,0e0h,0e0h,0e2h,0feh,000h	; add4  ........
	defb 0f0h,0e0h,0f0h,0b8h,01ch,00eh,007h,002h	; addc  ........
	defb 0e2h,0f2h,0f2h,0eah,0eah,0e6h,0f6h,000h	; ade4  ........
	defb 038h,074h,0e2h,0e2h,0e2h,074h,038h,000h	; adec  8t...t8.
	defb 0fch,0e2h,0e2h,0fch,0e0h,0e0h,0f0h,000h	; adf4  ........
	defb 03ch,062h,0cdh,0d1h,0d1h,0cdh,062h,03ch	; adfc  <b....b<
	defb 0fch,0e2h,0e2h,0fch,0e8h,0e4h,0f2h,000h	; ae04  ........
	defb 07ch,0e2h,0e0h,07ch,00eh,08eh,07ch,000h	; ae0c  |..|..|.
	defb 0feh,0bah,038h,038h,038h,038h,07ch,000h	; ae14  ..8888|.
	defb 0f2h,0e2h,0e2h,0e2h,0e2h,0e2h,07ch,000h	; ae1c  ......|.
	defb 000h,001h,003h,007h,00fh,01fh,03fh,07fh	; ae24  ......?.
	defb 0f2h,0e2h,0e2h,0eah,0eah,0f6h,074h,000h	; ae2c  ......t.
	defb 0e2h,0f4h,078h,038h,03ch,05eh,08eh,000h	; ae34  ..x8<^..
	defb 0e2h,0e2h,074h,07ch,038h,038h,07ch,000h	; ae3c  ..t|88|.
	defb 001h,003h,007h,00fh,01fh,03fh,07fh,0ffh	; ae44  .....?..
	defb 000h,002h,006h,006h,006h,006h,002h,000h	; ae4c  ........
	defb 000h,07ah,036h,006h,006h,006h,01ah,03ch	; ae54  .z6....<
	defb 040h,060h,060h,060h,040h,038h,07ch,000h	; ae5c  @```@8|.
	defb 002h,006h,006h,006h,006h,03ah,07ch,000h	; ae64  .....:|.
	defb 000h,002h,006h,046h,066h,066h,05ah,03ch	; ae6c  ...FffZ<
	defb 000h,078h,030h,040h,060h,060h,058h,03ch	; ae74  .x0@``X<
	defb 042h,066h,066h,066h,046h,03ah,07ch,000h	; ae7c  BfffF:|.
	defb 002h,006h,006h,006h,006h,002h,000h,000h	; ae84  ........
	defb 000h,07ah,036h,046h,066h,066h,05ah,03ch	; ae8c  .z6FffZ<
	defb 000h,07ah,036h,046h,066h,066h,042h,000h	; ae94  .z6FffB.
	defb 0c0h,030h,0c8h,0f6h,0f9h,0feh,0ffh,01fh	; ae9c  .0......
	defb 000h,000h,000h,000h,000h,0c0h,020h,0d8h	; aea4  ...... .
	defb 0e3h,01ch,003h,000h,000h,000h,000h,000h	; aeac  ........
	defb 0e4h,07bh,08ch,073h,00eh,001h,000h,000h	; aeb4  .{.s....
	defb 000h,000h,080h,060h,0b0h,0d8h,038h,000h	; aebc  ...`..8.
	defb 0ffh,000h,0ffh,0ffh,0ffh,0f0h,00fh,0f0h	; aec4  ........
	defb 0ffh,000h,0ffh,0f0h,00fh,0f0h,000h,000h	; aecc  ........
	defb 0feh,007h,0eeh,0f0h,000h,000h,000h,000h	; aed4  ........
	defb 000h,000h,000h,000h,000h,003h,01ch,0e3h	; aedc  ........
	defb 000h,000h,001h,00eh,073h,08ch,07bh,0e4h	; aee4  ....s.{.
	defb 000h,038h,0d8h,0b0h,060h,080h,000h,000h	; aeec  .8..`...
	defb 01fh,0ffh,0feh,0f9h,0f6h,0c8h,030h,0c0h	; aef4  ......0.
	defb 0d8h,020h,0c0h,000h,000h,000h,000h,000h	; aefc  . ......

; ----------------------------------------------------------------------
; DATOS dib_40: Largo, destino y dibujos: casillas 40 a 42, un cuarto de los
;   botones redondos
;   0xaf04..0xaf20  (28 bytes)
DATA_dib_40:
	defw 00018h,0d057h	; af04
	defb 000h,003h,00fh,01fh,037h,039h,078h,07ch	; af08  ....79x|
	defb 07ch,078h,039h,037h,01fh,00fh,003h,000h	; af10  |x97....
	defb 0feh,0feh,0f8h,080h,080h,0f8h,0feh,0feh	; af18  ........

; ----------------------------------------------------------------------
; DATOS dib_46: Largo, destino y dibujos: casillas 46 a 4A, lo de en medio de
;   los botones
;   0xaf20..0xaf4c  (44 bytes)
DATA_dib_46:
	defw 00028h,0d087h	; af20
	defb 0ffh,0e7h,0e7h,0e7h,0e7h,0c3h,0c3h,081h	; af24  ........
	defb 0c3h,0c3h,0e7h,0e7h,0e7h,0e7h,0ffh,0ffh	; af2c  ........
	defb 000h,000h,000h,003h,007h,00dh,018h,01ch	; af34  ........
	defb 01ch,018h,00dh,007h,001h,000h,000h,000h	; af3c  ........
	defb 03eh,03eh,038h,020h,020h,038h,03eh,03eh	; af44  >>8  8>>

; ----------------------------------------------------------------------
; DATOS dib_4e: Largo, destino y dibujos: casillas 4E a 5E, letras encendidas,
;   flechas y anillas
;   0xaf4c..0xafd8  (140 bytes)
DATA_dib_4e:
	defw 00088h,0d0c7h	; af4c
	defb 000h,000h,0e7h,0e7h,0e7h,0c3h,0c3h,081h	; af50  ........
	defb 0c3h,0c3h,0e7h,0e7h,0e7h,066h,000h,000h	; af58  .....f..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07eh,07eh,081h	; af60  .....~~.
	defb 07eh,0e7h,0dbh,0c3h,0dbh,0dbh,0ffh,07eh	; af68  ~......~
	defb 07eh,0c7h,0dbh,0c7h,0dbh,0c7h,0ffh,07eh	; af70  ~......~
	defb 07eh,0e7h,0dbh,0dfh,0dbh,0e7h,0ffh,07eh	; af78  ~......~
	defb 018h,03ch,07eh,018h,018h,018h,018h,018h	; af80  .<~.....
	defb 000h,004h,006h,0ffh,0ffh,006h,004h,000h	; af88  ........
	defb 018h,018h,018h,018h,018h,07eh,03ch,018h	; af90  .....~<.
	defb 000h,07eh,07eh,07eh,000h,000h,000h,000h	; af98  .~~~....
	defb 000h,00ch,00ch,00ch,00ch,00ch,00ch,00ch	; afa0  ........
	defb 03ch,07eh,0e7h,0c3h,0c3h,0e7h,07eh,03ch	; afa8  <~....~<
	defb 000h,020h,060h,0ffh,0ffh,060h,020h,000h	; afb0  . `..` .
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; afb8  ........
	defb 0c3h,066h,03ch,018h,03ch,066h,0c3h,000h	; afc0  .f<.<f..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; afc8  ........
	defb 000h,018h,018h,018h,018h,018h,018h,000h	; afd0  ........

; ----------------------------------------------------------------------
; DATOS dib_65: Largo, destino y dibujos: casillas 65 a FF, las frutas y las
;   paredes
;   0xafd8..0xb4b4  (1244 bytes)
DATA_dib_65:
	defw 004d8h,0d17fh	; afd8
	defb 000h,03ch,008h,010h,03ch,001h,003h,00fh	; afdc  .<..<...
	defb 000h,038h,03ch,07ch,0fch,0f8h,0f8h,0f0h	; afe4  .8<|....
	defb 03fh,07fh,07fh,07fh,07fh,03fh,01fh,000h	; afec  ?....?..
	defb 0f0h,0f0h,0e0h,0e0h,0c0h,080h,000h,000h	; aff4  ........
	defb 000h,001h,002h,007h,00fh,00fh,00fh,01fh	; affc  ........
	defb 000h,080h,040h,0e0h,090h,0d0h,0f0h,0f8h	; b004  ..@.....
	defb 01fh,03fh,061h,041h,023h,01fh,001h,000h	; b00c  .?aA#...
	defb 0f8h,0fch,086h,082h,0c4h,0f8h,080h,000h	; b014  ........
	defb 000h,000h,000h,000h,000h,000h,000h,001h	; b01c  ........
	defb 000h,000h,00eh,01eh,060h,060h,0a0h,020h	; b024  ....``. 
	defb 002h,01ch,02eh,03eh,03eh,01ch,000h,000h	; b02c  ...>>...
	defb 010h,010h,070h,0b8h,0f8h,0f8h,070h,000h	; b034  ..p...p.
	defb 000h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh	; b03c  ........
	defb 0ffh,0ffh,0ffh,0ffh,03fh,00fh,003h,000h	; b044  ....?...
	defb 03fh,00fh,003h,000h,000h,000h,000h,000h	; b04c  ?.......
	defb 000h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh	; b054  ........
	defb 080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh,0ffh	; b05c  ........
	defb 000h,001h,003h,007h,00fh,01fh,03fh,07fh	; b064  ......?.
	defb 0feh,0feh,0feh,0fch,0fch,0fch,0fch,0fch	; b06c  ........
	defb 0feh,0feh,0feh,000h,000h,000h,000h,000h	; b074  ........
	defb 000h,000h,007h,007h,007h,007h,000h,000h	; b07c  ........
	defb 000h,000h,0e0h,0e0h,0e0h,0e0h,000h,000h	; b084  ........
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; b08c  ????????
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0fch,0fch,0f8h	; b094  ........
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; b09c  ........
	defb 07fh,07fh,03fh,03fh,01fh,01fh,00fh,00fh	; b0a4  ..??....
	defb 0f0h,0f0h,0f8h,0f8h,0fch,0fch,0feh,000h	; b0ac  ........
	defb 0ffh,0ffh,0ffh,0ffh,03fh,01fh,00fh,007h	; b0b4  ....?...
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,000h	; b0bc  ........
	defb 003h,003h,007h,007h,007h,00fh,00fh,01fh	; b0c4  ........
	defb 000h,000h,000h,000h,000h,000h,080h,080h	; b0cc  ........
	defb 0c0h,0c0h,0c0h,0c0h,080h,080h,000h,000h	; b0d4  ........
	defb 000h,000h,00ch,03ch,0fch,0fch,0fch,0fch	; b0dc  ...<....
	defb 007h,007h,007h,003h,003h,001h,001h,000h	; b0e4  ........
	defb 000h,000h,000h,001h,003h,003h,007h,007h	; b0ec  ........
	defb 007h,03fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b0f4  .?......
	defb 007h,00fh,00fh,00fh,01fh,01fh,01fh,01fh	; b0fc  ........
	defb 0e0h,0c0h,0c0h,0c0h,080h,080h,080h,080h	; b104  ........
	defb 000h,000h,001h,001h,003h,003h,007h,007h	; b10c  ........
	defb 07fh,0feh,0fch,0f8h,0f0h,0f0h,0e0h,0e0h	; b114  ........
	defb 000h,000h,000h,003h,00fh,01fh,03fh,07fh	; b11c  ......?.
	defb 000h,01fh,0ffh,0ffh,0ffh,0f8h,0e0h,080h	; b124  ........
	defb 03eh,03eh,03eh,03ch,03ch,03ch,038h,038h	; b12c  >>><<<88
	defb 003h,003h,001h,001h,001h,000h,000h,000h	; b134  ........
	defb 01fh,00fh,00fh,00fh,007h,007h,007h,003h	; b13c  ........
	defb 07fh,07fh,07fh,03fh,03fh,03fh,01fh,01fh	; b144  ...???..
	defb 0feh,0feh,0feh,0fch,0fch,0fch,0f8h,0f8h	; b14c  ........
	defb 0f8h,0f0h,0f0h,0f0h,0e0h,0e0h,0e0h,0c0h	; b154  ........
	defb 0c0h,0c0h,080h,080h,080h,000h,000h,000h	; b15c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0fch,0f8h,0f0h,0e0h	; b164  ........
	defb 0ffh,0ffh,0f0h,0f0h,000h,000h,000h,000h	; b16c  ........
	defb 0e0h,0c0h,0c0h,0c0h,080h,080h,080h,080h	; b174  ........
	defb 0ffh,0ffh,0ffh,0ffh,00fh,003h,001h,001h	; b17c  ........
	defb 000h,000h,000h,000h,000h,001h,001h,003h	; b184  ........
	defb 003h,007h,007h,00fh,00fh,01fh,01fh,03fh	; b18c  .......?
	defb 03fh,07fh,07fh,0ffh,07fh,03fh,01fh,00fh	; b194  ?....?..
	defb 007h,003h,001h,000h,000h,000h,000h,000h	; b19c  ........
	defb 000h,000h,000h,000h,0f8h,0ffh,0ffh,0ffh	; b1a4  ........
	defb 000h,000h,000h,000h,000h,0c0h,0f8h,0feh	; b1ac  ........
	defb 000h,080h,0c0h,0c0h,0e0h,0e0h,0e0h,0f0h	; b1b4  ........
	defb 0f0h,0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f8h	; b1bc  ........
	defb 0ffh,001h,000h,000h,000h,000h,000h,000h	; b1c4  ........
	defb 0ffh,0ffh,00fh,000h,000h,000h,000h,000h	; b1cc  ........
	defb 0ffh,0ffh,0ffh,0ffh,01fh,007h,001h,000h	; b1d4  ........
	defb 07fh,03fh,01fh,01fh,00fh,00fh,007h,007h	; b1dc  .?......
	defb 007h,003h,003h,003h,001h,001h,001h,001h	; b1e4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0fch,0f0h,0c0h,000h	; b1ec  ........
	defb 0fch,0f0h,0c0h,000h,000h,000h,000h,000h	; b1f4  ........
	defb 01ch,038h,070h,0e0h,0e0h,000h,000h,000h	; b1fc  .8p.....
	defb 0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; b204  ........
	defb 0c0h,0e0h,0e0h,0f0h,078h,038h,03ch,01eh	; b20c  ....x8<.
	defb 00eh,00fh,007h,003h,003h,001h,000h,000h	; b214  ........
	defb 03ch,03ch,03ch,03ch,03ch,03ch,03ch,03ch	; b21c  <<<<<<<<
	defb 03ch,03ch,03ch,03ch,03fh,03fh,03fh,03fh	; b224  <<<<????
	defb 03ch,03ch,03ch,03ch,0fch,0fch,0fch,0fch	; b22c  <<<<....
	defb 000h,001h,003h,007h,00fh,01fh,03fh,03fh	; b234  ......??
	defb 000h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0fch	; b23c  ........
	defb 03fh,03fh,01fh,00fh,007h,003h,001h,000h	; b244  ??......
	defb 0fch,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h	; b24c  ........
	defb 07fh,03fh,03fh,01fh,00fh,00fh,007h,003h	; b254  .??.....
	defb 003h,001h,000h,000h,000h,000h,000h,000h	; b25c  ........
	defb 0ffh,0ffh,0ffh,0ffh,07fh,03fh,03fh,01fh	; b264  .....??.
	defb 00fh,00fh,007h,003h,003h,001h,000h,000h	; b26c  ........
	defb 0f0h,0f0h,0e0h,0c0h,0c0h,080h,000h,000h	; b274  ........
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0fch,0fch,0f8h	; b27c  ........
	defb 0c0h,080h,000h,000h,000h,000h,000h,000h	; b284  ........
	defb 0feh,0fch,0fch,0f8h,0f0h,0f0h,0e0h,0c0h	; b28c  ........
	defb 003h,007h,00fh,00fh,01fh,03fh,03fh,07fh	; b294  .....??.
	defb 000h,000h,000h,000h,000h,000h,001h,003h	; b29c  ........
	defb 01fh,03fh,03fh,07fh,0ffh,0ffh,0ffh,0ffh	; b2a4  .??.....
	defb 000h,000h,001h,003h,003h,007h,00fh,00fh	; b2ac  ........
	defb 000h,000h,080h,0c0h,0c0h,0e0h,0f0h,0f0h	; b2b4  ........
	defb 0f8h,0fch,0fch,0feh,0ffh,0ffh,0ffh,0ffh	; b2bc  ........
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h	; b2c4  ........
	defb 0c0h,0e0h,0f0h,0f0h,0f8h,0fch,0fch,0feh	; b2cc  ........
	defb 03fh,01fh,007h,003h,000h,000h,000h,000h	; b2d4  ?.......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,01fh,00fh	; b2dc  ........
	defb 003h,001h,000h,000h,000h,000h,000h,000h	; b2e4  ........
	defb 0ffh,0ffh,07fh,03fh,00fh,007h,001h,000h	; b2ec  ...?....
	defb 0ffh,0ffh,0feh,0fch,0f0h,0e0h,080h,000h	; b2f4  ........
	defb 0c0h,080h,000h,000h,000h,000h,000h,000h	; b2fc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0f8h,0f0h	; b304  ........
	defb 0fch,0f8h,0e0h,0c0h,000h,000h,000h,000h	; b30c  ........
	defb 000h,000h,000h,000h,003h,007h,01fh,03fh	; b314  .......?
	defb 00fh,01fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh	; b31c  ........
	defb 000h,000h,000h,000h,000h,000h,001h,003h	; b324  ........
	defb 000h,001h,007h,00fh,03fh,07fh,0ffh,0ffh	; b32c  ....?...
	defb 000h,080h,0e0h,0f0h,0fch,0feh,0ffh,0ffh	; b334  ........
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h	; b33c  ........
	defb 0f0h,0f8h,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; b344  ........
	defb 000h,000h,000h,000h,0c0h,0e0h,0f8h,0fch	; b34c  ........
	defb 000h,000h,000h,001h,001h,001h,003h,003h	; b354  ........
	defb 003h,007h,007h,007h,00fh,00fh,00fh,01fh	; b35c  ........
	defb 01fh,01fh,03fh,03fh,03fh,07fh,07fh,07fh	; b364  ..???...
	defb 0f8h,0f8h,0fch,0fch,0fch,0feh,0feh,0feh	; b36c  ........
	defb 0c0h,0e0h,0e0h,0e0h,0f0h,0f0h,0f0h,0f8h	; b374  ........
	defb 000h,000h,000h,080h,080h,080h,0c0h,0c0h	; b37c  ........
	defb 01fh,003h,000h,000h,000h,000h,000h,000h	; b384  ........
	defb 0ffh,0ffh,07fh,00fh,001h,000h,000h,000h	; b38c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,03fh,007h,000h	; b394  .....?..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0e0h,000h	; b39c  ........
	defb 0ffh,0ffh,0feh,0f0h,080h,000h,000h,000h	; b3a4  ........
	defb 0f8h,0c0h,000h,000h,000h,000h,000h,000h	; b3ac  ........
	defb 000h,000h,000h,000h,000h,000h,003h,01fh	; b3b4  ........
	defb 000h,000h,000h,001h,00fh,07fh,0ffh,0ffh	; b3bc  ........
	defb 000h,007h,03fh,0ffh,0ffh,0ffh,0ffh,0ffh	; b3c4  ..?.....
	defb 000h,0e0h,0fch,0ffh,0ffh,0ffh,0ffh,0ffh	; b3cc  ........
	defb 000h,000h,000h,080h,0f0h,0feh,0ffh,0ffh	; b3d4  ........
	defb 000h,000h,000h,000h,000h,000h,0c0h,0f8h	; b3dc  ........
	defb 007h,007h,003h,003h,001h,001h,000h,000h	; b3e4  ........
	defb 07fh,07fh,03fh,03fh,01fh,01fh,00fh,00fh	; b3ec  ..??....
	defb 0feh,0feh,0fch,0fch,0f8h,0f8h,0f0h,0f0h	; b3f4  ........
	defb 0e0h,0e0h,0c0h,0c0h,080h,080h,000h,000h	; b3fc  ........
	defb 000h,000h,001h,001h,003h,003h,007h,007h	; b404  ........
	defb 00fh,00fh,01fh,01fh,03fh,03fh,07fh,07fh	; b40c  ....??..
	defb 0f0h,0f0h,0f8h,0f8h,0fch,0fch,0feh,0feh	; b414  ........
	defb 000h,000h,080h,080h,0c0h,0c0h,0e0h,0e0h	; b41c  ........
	defb 03fh,00fh,003h,000h,000h,000h,000h,000h	; b424  ?.......
	defb 0ffh,0ffh,0ffh,0ffh,03fh,00fh,003h,000h	; b42c  ....?...
	defb 000h,000h,000h,000h,000h,003h,00fh,03fh	; b434  .......?
	defb 000h,003h,00fh,03fh,0ffh,0ffh,0ffh,0ffh	; b43c  ...?....
	defb 000h,0c0h,0f0h,0fch,0ffh,0ffh,0ffh,0ffh	; b444  ........
	defb 000h,000h,000h,000h,000h,0c0h,0f0h,0fch	; b44c  ........
	defb 000h,001h,003h,003h,000h,000h,000h,000h	; b454  ........
	defb 07fh,03fh,01fh,00fh,007h,003h,001h,000h	; b45c  .?......
	defb 0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h	; b464  ........
	defb 000h,001h,003h,007h,00fh,01fh,03fh,07fh	; b46c  ......?.
	defb 000h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh	; b474  ........
	defb 0fch,0fbh,0f4h,0f4h,0f4h,0f4h,0fbh,0fch	; b47c  ........
	defb 03fh,0dfh,02fh,02fh,02fh,02fh,0dfh,03fh	; b484  ?.////.?
	defb 0ffh,0ffh,0ffh,0ffh,000h,000h,000h,000h	; b48c  ........
	defb 000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b494  ........
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; b49c  ????????
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; b4a4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b4ac  ........

; ----------------------------------------------------------------------
; DATOS dib_fin: Un largo de cero: no hay mas
;   0xb4b4..0xb4b6  (2 bytes)
DATA_dib_fin:
	defb 000h,000h	; b4b4

; ----------------------------------------------------------------------
; DATOS col_mesa: Los colores de las 256 casillas, encogidos
;   0xb4b6..0xb620  (362 bytes)
DATA_col_mesa:
	defb 050h,004h,0f4h,0f4h,050h,018h,0f4h,0f0h,050h,004h,074h,074h,050h,00ch,0f4h,0f0h	; b4b6  P...P...P.ttP...
	defb 050h,008h,094h,094h,050h,004h,0f4h,0f0h,050h,004h,074h,074h,050h,020h,0f4h,0f0h	; b4c6  P...P...P.ttP ..
	defb 050h,004h,0f4h,0f4h,050h,00ch,0f4h,0f0h,050h,004h,0afh,09fh,050h,028h,080h,080h	; b4d6  P...P...P...P(..
	defb 050h,06fh,0f4h,0f4h,0f4h,014h,0f4h,050h,003h,0f6h,0f6h,050h,008h,0f4h,0f4h,014h	; b4e6  Po.....P...P....
	defb 0f4h,050h,003h,0f6h,0f6h,0f4h,050h,003h,0f6h,0f6h,0f6h,043h,046h,050h,003h,0f6h	; b4f6  .P....P....CFP..
	defb 0f6h,0f6h,050h,020h,014h,014h,03fh,031h,031h,031h,03fh,036h,03ch,04ch,074h,050h	; b506  ..P ..?111?6<LtP
	defb 003h,071h,071h,074h,074h,050h,003h,071h,071h,074h,074h,050h,002h,071h,071h,071h	; b516  .qqttP.qqttP.qqq
	defb 050h,00dh,074h,074h,0a4h,0f4h,0f4h,014h,050h,002h,0a4h,0a4h,044h,050h,003h,0f4h	; b526  P.tt....P...DP..
	defb 0f4h,014h,0b4h,0b4h,050h,002h,0bdh,0bdh,0b4h,0b4h,050h,004h,074h,074h,050h,008h	; b536  ....P.....P.ttP.
	defb 080h,080h,050h,004h,094h,094h,050h,003h,0e4h,0e4h,014h,0e4h,0f4h,050h,003h,0f1h	; b546  ..P...P......P..
	defb 0f1h,0f4h,0f4h,050h,003h,0f1h,0f1h,0f4h,0f4h,050h,002h,0f1h,0f1h,0f1h,050h,00dh	; b556  ...P.....P....P.
	defb 0f4h,0f4h,050h,002h,01fh,01fh,01fh,0dfh,0dfh,0dfh,0cfh,0cfh,0cfh,050h,00ah,0dfh	; b566  ..P..........P..
	defb 0dfh,0dfh,0afh,09fh,09fh,050h,003h,0afh,0afh,09fh,09fh,050h,00ah,0afh,0afh,0afh	; b576  .....P.....P....
	defb 050h,004h,06fh,06fh,050h,002h,02fh,02fh,050h,002h,06fh,06fh,06fh,050h,002h,08fh	; b586  P.ooP.//P.oooP..
	defb 08fh,08fh,050h,002h,06fh,06fh,050h,002h,08fh,08fh,08fh,06fh,050h,00ch,094h,094h	; b596  ..P.ooP....oP...
	defb 050h,004h,0f4h,0f4h,050h,004h,0afh,09fh,050h,004h,094h,094h,0afh,09fh,0a1h,050h	; b5a6  P...P...P......P
	defb 002h,094h,0a4h,094h,0fah,0f9h,01ah,050h,005h,094h,0a4h,014h,050h,003h,0a4h,094h	; b5b6  .......P....P...
	defb 0a4h,014h,050h,004h,0a4h,094h,0a4h,014h,050h,003h,0a4h,094h,0a4h,014h,050h,003h	; b5c6  ..P.....P.....P.
	defb 0a4h,094h,0a4h,014h,050h,003h,0a4h,094h,0a4h,014h,050h,003h,0a4h,094h,0a4h,091h	; b5d6  ....P.....P.....
	defb 050h,007h,0a4h,094h,0a4h,091h,050h,037h,0a4h,094h,0a4h,014h,050h,01ah,0a4h,094h	; b5e6  P.....P7....P...
	defb 0a1h,050h,002h,094h,0a4h,094h,0a1h,014h,050h,008h,0a4h,094h,0a1h,050h,022h,094h	; b5f6  .P......P....P".
	defb 0a4h,091h,050h,01dh,0a4h,094h,014h,051h,03dh,094h,0a4h,094h,050h,008h,0afh,09fh	; b606  ..P....Q=...P...
	defb 050h,002h,0a4h,094h,0a1h,050h,011h,094h,0a4h,094h	; b616  P....P....

; ----------------------------------------------------------------------
; DATOS dib_choque: Las casillas 26 a 38 como las nota la bola: las puertas y
;   dianas inclinadas, y el hueco de los flippers
;   0xb620..0xb6b8  (152 bytes)
DATA_dib_choque:
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; b620  ........
	defb 07fh,03fh,01fh,08fh,0c7h,0e3h,071h,038h	; b628  .?....q8
	defb 0feh,0fch,0f8h,0f1h,0e3h,0c7h,08eh,01ch	; b630  ........
	defb 07fh,03fh,01fh,08fh,0c7h,0e3h,071h,038h	; b638  .?....q8
	defb 0feh,0fch,0f8h,0f1h,0e3h,0c7h,08eh,01ch	; b640  ........
	defb 07fh,03fh,01fh,08fh,0c7h,0e3h,071h,038h	; b648  .?....q8
	defb 000h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; b650  ........
	defb 07fh,03fh,01fh,08fh,0c7h,0e3h,071h,038h	; b658  .?....q8
	defb 0c7h,0c7h,0feh,0fch,0fch,038h,070h,000h	; b660  .....8p.
	defb 01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch	; b668  ........
	defb 000h,000h,000h,000h,000h,000h,000h,001h	; b670  ........
	defb 001h,001h,001h,001h,001h,001h,001h,001h	; b678  ........
	defb 000h,000h,000h,000h,000h,000h,000h,080h	; b680  ........
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; b688  ........
	defb 000h,000h,000h,000h,000h,000h,000h,010h	; b690  ........
	defb 000h,000h,000h,000h,000h,000h,004h,00ch	; b698  ........
	defb 000h,000h,000h,000h,000h,000h,020h,030h	; b6a0  ...... 0
	defb 000h,000h,00ch,00ch,00ch,000h,000h,000h	; b6a8  ........
	defb 000h,000h,030h,030h,030h,000h,000h,000h	; b6b0  ..000...

; ----------------------------------------------------------------------
; DATOS mesa: La mesa: 86 filas de 18 casillas. 0 n son n huecos; 1, un hueco
;   0xb6b8..0xb9b3  (763 bytes)
DATA_mesa:
	defb 0ffh,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h	; b6b8  ................
	defb 0ffh,0ffh,0f6h,000h,00fh,0a2h,0a3h,000h,00fh,09ah,09eh,09fh,0d3h,000h,006h,0b5h	; b6c8  ................
	defb 0abh,000h,006h,09bh,0ffh,0ffh,0feh,05eh,0feh,05eh,0feh,05eh,0d8h,001h,0ach,000h	; b6d8  .......^.^.^....
	defb 006h,09ch,0ffh,0ffh,0feh,001h,07dh,001h,07dh,001h,0d7h,000h,008h,09dh,0fbh,099h	; b6e8  ......}.}.......
	defb 0feh,000h,005h,0f5h,000h,00bh,0c1h,000h,00fh,0aah,001h,0ffh,000h,00eh,0eah,0e9h	; b6f8  ................
	defb 0eah,0ffh,000h,00eh,0a9h,001h,0ebh,0ffh,000h,010h,0f5h,0ffh,0f8h,000h,00fh,0f7h	; b708  ................
	defb 0ffh,0c8h,000h,00eh,0f4h,0c5h,0cbh,000h,010h,0c6h,001h,0adh,001h,071h,000h,00ah	; b718  .............q..
	defb 076h,001h,0adh,001h,05eh,0adh,05eh,072h,071h,000h,008h,076h,00bh,05eh,0adh,05eh	; b728  v...^.^rq..v.^.^
	defb 001h,0aeh,0f3h,001h,073h,000h,008h,00ch,001h,0f0h,0afh,001h,001h,0c4h,0c5h,0f2h	; b738  ....s...........
	defb 0f3h,000h,008h,0f0h,0f1h,0cah,0cbh,001h,0d1h,001h,0c6h,0c7h,0f9h,000h,008h,0fah	; b748  ................
	defb 0c8h,0c9h,001h,0ceh,0d2h,0d3h,000h,002h,0ffh,000h,008h,0ffh,000h,002h,0cch,0cdh	; b758  ................
	defb 0ffh,0ffh,0b1h,001h,0ffh,0e4h,0e5h,000h,004h,0e0h,0e1h,0ffh,001h,0b0h,0ffh,0ffh	; b768  ................
	defb 0ffh,0ffh,0b3h,001h,0dch,0ffh,0ffh,0e3h,000h,002h,0e2h,0ffh,0ffh,0ddh,001h,0b2h	; b778  ................
	defb 0ffh,0ffh,0ffh,0f6h,000h,003h,0dah,0dbh,0deh,000h,002h,0dbh,0deh,0dfh,000h,003h	; b788  ................
	defb 0f5h,0ffh,0ffh,000h,010h,0ffh,0f6h,000h,010h,0f5h,000h,007h,079h,000h,002h,07ah	; b798  ............y..z
	defb 000h,007h,000h,012h,000h,012h,000h,011h,017h,074h,000h,00fh,017h,01bh,075h,074h	; b7a8  .........t....ut
	defb 000h,00eh,0f5h,0ffh,0ffh,0ffh,000h,00fh,0ffh,096h,097h,000h,00fh,0ffh,098h,000h	; b7b8  ................
	defb 010h,0c5h,05eh,0adh,05eh,071h,000h,00dh,0c6h,001h,0adh,001h,072h,071h,000h,00ah	; b7c8  ..^.^q......rq..
	defb 0f7h,0feh,001h,001h,0aeh,0f3h,001h,073h,000h,009h,0f7h,0ffh,0feh,05eh,001h,0fdh	; b7d8  .......s.....^..
	defb 0ffh,0f2h,0f3h,000h,008h,0f7h,0ffh,0ffh,0b3h,001h,001h,0fdh,0ffh,0ffh,0f9h,000h	; b7e8  ................
	defb 008h,0fah,0ffh,0f6h,001h,0f7h,001h,0fdh,0ffh,081h,0f6h,000h,008h,081h,0f6h,001h	; b7f8  ................
	defb 0f7h,0ffh,001h,07bh,0f6h,000h,00ch,0f7h,0ffh,0ffh,000h,006h,0e0h,0e1h,0fch,0fch	; b808  ...{............
	defb 0fch,0fch,0fch,0fch,0fch,0ffh,0ffh,0ffh,000h,002h,08dh,08eh,0fbh,0fbh,0fbh,0fbh	; b818  ................
	defb 0fbh,0fbh,0fbh,0fbh,0fbh,0fbh,0fbh,0fbh,0a4h,0ffh,001h,08bh,08ch,000h,00eh,0a5h	; b828  ................
	defb 001h,089h,08ah,087h,088h,074h,000h,002h,059h,000h,005h,059h,001h,059h,0a6h,001h	; b838  .....t..Y..Y.Y..
	defb 0fdh,001h,086h,0ffh,075h,074h,000h,00bh,001h,0fdh,0edh,001h,0b4h,0ffh,075h,074h	; b848  ....ut........ut
	defb 001h,0eah,000h,003h,0f8h,001h,0b0h,094h,0d4h,001h,0fdh,0ech,001h,0b5h,0b6h,0ffh	; b858  ................
	defb 0ffh,0edh,0e6h,0fch,0fch,0fch,0ffh,001h,0fdh,095h,0d5h,001h,0fdh,0ffh,0edh,001h	; b868  ................
	defb 0b7h,081h,081h,07fh,001h,07eh,081h,081h,081h,001h,08fh,001h,0d6h,001h,0fdh,0ffh	; b878  .....~..........
	defb 0ech,000h,00ch,0eah,0ffh,001h,0fdh,0ffh,0bbh,000h,00ch,0e6h,0ffh,001h,0fdh,0b9h	; b888  ................
	defb 0bah,000h,00dh,0ffh,001h,0fdh,0b8h,000h,00eh,0ffh,001h,0fdh,000h,00fh,0ffh,001h	; b898  ................
	defb 0fdh,000h,00fh,0ffh,001h,0fdh,000h,00fh,092h,001h,0fdh,0edh,000h,00ah,0f0h,0f1h	; b8a8  ................
	defb 0edh,001h,091h,001h,0fdh,0ech,000h,008h,0f0h,0f1h,0ffh,0ffh,0ech,001h,090h,001h	; b8b8  ................
	defb 0fdh,0f9h,000h,008h,0fah,0ffh,0ffh,0ffh,0ffh,000h,002h,001h,0fdh,0ffh,000h,008h	; b8c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,000h,002h,001h,0fdh,0ffh,000h,008h,0ffh,0ffh,0ffh,0ffh	; b8d8  ................
	defb 0f6h,001h,0eah,001h,0b2h,0ffh,0f2h,0f3h,000h,004h,0f0h,0f1h,0ffh,0ffh,0ffh,0f6h	; b8e8  ................
	defb 000h,002h,0ebh,000h,002h,0eeh,0efh,081h,000h,004h,0ffh,0ffh,0ffh,0ffh,0f6h,000h	; b8f8  ................
	defb 002h,0eah,0ffh,000h,009h,0f5h,081h,081h,0f6h,000h,003h,0ebh,0ffh,001h,0cch,000h	; b908  ................
	defb 00bh,007h,001h,0eah,0b9h,0dch,001h,07bh,000h,00ch,0cch,0cdh,0ech,001h,000h,00eh	; b918  .......{........
	defb 0eeh,0efh,0ffh,0f8h,000h,00fh,059h,0eeh,080h,000h,00eh,0ffh,0d0h,083h,0a6h,000h	; b928  ......Y.........
	defb 00eh,0ffh,0ffh,084h,0d4h,0c0h,000h,00dh,0ffh,0bbh,001h,082h,0c1h,0c2h,000h,00ch	; b938  ................
	defb 07ch,0bah,0bdh,0beh,0ffh,0c3h,000h,00eh,0bch,0ffh,0ffh,0ffh,000h,00eh,0c4h,0c5h	; b948  |...............
	defb 0ffh,0c8h,000h,00fh,0c6h,0cbh,000h,00eh,076h,0feh,001h,05eh,0adh,05eh,071h,000h	; b958  ........v..^.^q.
	defb 00ah,076h,05dh,0b3h,05eh,052h,0adh,051h,072h,071h,000h,008h,076h,00bh,00ch,001h	; b968  .v].^R.Qrq..v...
	defb 053h,001h,0aeh,0f3h,001h,073h,000h,008h,00ch,001h,0f0h,085h,001h,001h,0b2h,0ffh	; b978  S....s..........
	defb 0f2h,0f3h,000h,008h,0f0h,0f1h,0ffh,0feh,001h,000h,002h,0eeh,0efh,0f9h,000h,008h	; b988  ................
	defb 0fah,0ddh,0deh,0dfh,001h,0f8h,000h,010h,0f7h,0ffh,0f8h,000h,00eh,0f7h,0ffh,0ffh	; b998  ................
	defb 0ffh,0f8h,000h,00ch,0f7h,0ffh,0ffh,000h,012h,000h,012h	; b9a8  ...........

; ----------------------------------------------------------------------
; DATOS letras_titulo: Once letras que no usa la mesa: por donde y ocho bytes;
;   un 0 al final. Desde B9D7, la M y la V
;   0xb9b3..0xba17  (100 bytes)
DATA_letras_titulo:
	defb 008h,000h,000h,000h,000h,000h,030h,030h,000h	; b9b3  ......00.
	defb 038h,0feh,0e0h,0e0h,0fch,0e0h,0e0h,0f0h,000h	; b9bc  8........
	defb 058h,03eh,01ch,01ch,01ch,09ch,09ch,078h,000h	; b9c5  X>.....x.
	defb 060h,0f2h,0e4h,0e8h,0f0h,0e8h,0e4h,0f2h,000h	; b9ce  `........
	defb 070h,0e2h,0f6h,0f6h,0eah,0e2h,0e2h,0f2h,000h	; b9d7  p........
	defb 0b8h,0f2h,0e2h,0e2h,0e2h,0e2h,074h,038h,000h	; b9e0  ......t8.
	defb 0d8h,000h,000h,000h,07ch,07ch,000h,000h,000h	; b9e9  ....||...
	defb 0e0h,038h,078h,078h,038h,038h,038h,07ch,000h	; b9f2  .8xx888|.
	defb 0e8h,07ch,0e2h,0e2h,07eh,002h,0e6h,07ch,000h	; b9fb  .|..~..|.
	defb 0f0h,07ch,0e2h,0e2h,07ch,0e2h,0e2h,07ch,000h	; ba04  .|..|..|.
	defb 0f8h,01ch,03ch,05ch,09ch,0feh,01ch,03eh,000h	; ba0d  ..<\...>.
	defb 000h	; ba16

; ----------------------------------------------------------------------
; DATOS dib_titulo: El rotulo, encogido: 0, FE y FF llevan detras cuantos son
;   0xba17..0xbc33  (540 bytes)
DATA_dib_titulo:
	defb 03fh,07fh,0ffh,00eh,0f8h,0ffh,007h,000h,002h,080h,0c0h,0e0h,0e0h,0f1h,0f1h,000h	; ba17  ?...............
	defb 001h,001h,00fh,03fh,07fh,0f8h,0e0h,0c0h,000h,001h,0f8h,0ffh,004h,07fh,0ffh,001h	; ba27  ...?............
	defb 000h,003h,0c0h,0e0h,0f0h,0f8h,0f8h,007h,01fh,03fh,07fh,07fh,0ffh,003h,0c0h,0f0h	; ba37  .........?......
	defb 0f8h,0fch,0fch,0feh,003h,0e0h,0f8h,0fch,0feh,004h,0fch,000h,002h,080h,0c0h,0e0h	; ba47  ................
	defb 0e0h,0f0h,0f0h,0ffh,001h,0fch,0f8h,0f8h,0f8h,0fch,0ffh,003h,07fh,03fh,03fh,03fh	; ba57  .............???
	defb 07fh,0ffh,002h,0f3h,0f3h,0f3h,0f7h,0f7h,0e7h,0e7h,0e7h,083h,087h,08fh,0cfh,0ffh	; ba67  ................
	defb 001h,09fh,00fh,00fh,0fch,0fch,0fch,0feh,00dh,0ffh,002h,080h,000h,002h,080h,0ffh	; ba77  ................
	defb 002h,0f8h,0e0h,000h,004h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0e0h,0e0h,0e0h,0ffh	; ba87  ................
	defb 006h,0feh,001h,0fch,0ffh,004h,0c0h,01fh,0ffh,005h,0fch,000h,001h,0e0h,0feh,001h	; ba97  ................
	defb 0ffh,001h,0c7h,0c3h,083h,003h,001h,000h,002h,0c0h,09fh,0ffh,006h,07fh,0feh,001h	; baa7  ................
	defb 0fch,0fch,0fch,0f8h,0f8h,0f0h,0e0h,0ffh,007h,000h,001h,0feh,007h,03eh,0ffh,007h	; bab7  .............>..
	defb 03fh,0fdh,0f9h,0fbh,0fbh,0fbh,0fbh,0f9h,0fdh,0f8h,0e3h,0cfh,0dfh,0dfh,0cfh,0efh	; bac7  ?...............
	defb 0e7h,00fh,0e1h,0fch,0ffh,005h,0f8h,0feh,001h,03fh,087h,0f0h,0feh,001h,0ffh,002h	; bad7  .........?......
	defb 03fh,00fh,0c1h,0f0h,0feh,001h,01fh,0c3h,0f8h,0ffh,002h,0f8h,000h,002h,080h,0f0h	; bae7  ?...............
	defb 0fch,0c0h,000h,007h,08fh,0e7h,0f3h,0fbh,0f9h,0fdh,0fdh,0fdh,0f0h,0f8h,0fch,0fch	; baf7  ................
	defb 0feh,004h,000h,002h,0c0h,0f0h,0feh,001h,01fh,0c3h,0f8h,000h,005h,080h,0f0h,0fch	; bb07  ................
	defb 0ffh,003h,080h,000h,002h,080h,0ffh,001h,0f0h,0f0h,0e0h,000h,004h,0c0h,00fh,038h	; bb17  ...............8
	defb 060h,05fh,0dch,0dch,0dfh,0ddh,080h,0e0h,030h,090h,058h,058h,098h,018h,000h,004h	; bb27  `_......0.XX....
	defb 001h,003h,003h,007h,007h,01fh,07fh,0ffh,005h,0c0h,0f0h,0fch,0feh,001h,0ffh,004h	; bb37  ................
	defb 000h,005h,080h,080h,0c0h,007h,007h,00fh,00fh,00fh,01fh,01fh,01fh,0ffh,001h,0fch	; bb47  ................
	defb 0f8h,0f8h,0f8h,0fch,0ffh,003h,07fh,03fh,03fh,03fh,07fh,0ffh,002h,0c0h,0c0h,0e0h	; bb57  .......???......
	defb 0e0h,0e0h,0f0h,0f0h,0f0h,0ffh,003h,0fch,0f8h,0f8h,0f8h,0fch,0ffh,003h,07fh,03fh	; bb67  ...............?
	defb 03fh,03fh,07fh,0c0h,0f0h,0f8h,0fch,0fch,0feh,003h,01fh,03fh,03fh,03fh,03fh,03fh	; bb77  ??.........?????
	defb 07fh,07fh,0ffh,003h,0fch,0f8h,0f8h,0f8h,0f8h,0ffh,003h,07fh,03fh,03fh,03fh,03fh	; bb87  ............????
	defb 0f0h,0f8h,0f8h,0f8h,0f8h,0f8h,0fch,0fch,07fh,07fh,07fh,07fh,0ffh,004h,0f8h,0f8h	; bb97  ................
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,0fch,0fch	; bba7  ......????????..
	defb 0fch,0fch,0feh,004h,0c0h,0c0h,080h,000h,004h,0c0h,0dch,05eh,060h,038h,00fh,000h	; bbb7  ...........^`8..
	defb 003h,098h,050h,030h,0e0h,080h,000h,003h,0fch,0feh,001h,0ffh,004h,07fh,03fh,0f0h	; bbc7  ..P0..........?.
	defb 07fh,03fh,08fh,0e1h,0fch,0ffh,003h,00fh,0e0h,0ffh,002h,01fh,0c0h,0fch,0ffh,002h	; bbd7  .?..............
	defb 07fh,000h,001h,0ffh,002h,01fh,000h,001h,0ffh,003h,07fh,000h,001h,0feh,001h,0ffh	; bbe7  ................
	defb 001h,007h,01fh,0c7h,0f1h,0feh,002h,001h,0ffh,002h,000h,001h,0c0h,0f0h,0f8h,0fch	; bbf7  ................
	defb 0fch,0fch,0f8h,0ffh,006h,07fh,03fh,0ffh,008h,0fdh,0fdh,0fdh,0f9h,0fbh,0f3h,0e7h	; bc07  ......?.........
	defb 08fh,0feh,003h,0fch,0fch,0f8h,0f0h,0c0h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f0h,0e0h	; bc17  ................
	defb 03fh,03fh,03fh,03fh,03fh,03fh,01fh,00fh,0feh,006h,0fch,0f8h	; bc27  ??????......

; ----------------------------------------------------------------------
; DATOS let_rotulo: ROLLER BALL, en casillas
;   0xbc33..0xbcef  (188 bytes)
DATA_let_rotulo:
	defb 015h,020h,021h,022h,023h,024h,025h,026h,027h,028h,027h,028h,020h,021h,021h,029h	; bc33  . !"#$%&'('( !!)
	defb 020h,021h,022h,02ah,04ah,04bh,00bh,015h,021h,02bh,02ch,02dh,02eh,021h,02fh,021h	; bc43   !"*JK..!+,-.!/!
	defb 030h,021h,030h,021h,021h,031h,032h,021h,02bh,02ch,033h,060h,061h,00bh,013h,034h	; bc53  0!0!!12!+,3`a..4
	defb 035h,036h,037h,038h,021h,039h,021h,030h,03ah,03bh,03ah,03ch,048h,049h,034h,035h	; bc63  5678!9!0:;:<HI45
	defb 036h,043h,00dh,015h,03dh,03eh,03fh,040h,041h,042h,043h,021h,021h,021h,044h,021h	; bc73  6C..=>?@ABC!!!D!
	defb 044h,021h,045h,03dh,03eh,03fh,040h,046h,047h,00bh,016h,062h,063h,064h,065h,066h	; bc83  D!E=>?@FG..bcdef
	defb 067h,068h,069h,06ah,06ah,06bh,06ah,06bh,06ah,06ch,062h,063h,064h,065h,066h,067h	; bc93  ghijjkjkjlbcdefg
	defb 068h,02eh,00ch,020h,021h,022h,02ah,04ch,04dh,04eh,04fh,027h,028h,027h,028h,014h	; bca3  h.. !"*LMNO'('(.
	defb 00ch,021h,02bh,02ch,033h,050h,051h,052h,053h,021h,030h,021h,030h,014h,00ch,021h	; bcb3  .!+,3PQRS!0!0..!
	defb 054h,055h,056h,057h,058h,059h,05ah,021h,030h,03ah,03bh,014h,00eh,021h,021h,021h	; bcc3  TUVWXYZ!0:;..!!!
	defb 030h,05bh,05ch,05dh,05eh,021h,021h,021h,044h,021h,045h,012h,00eh,069h,06ah,06ah	; bcd3  0[\]^!!!D!E..ijj
	defb 06ch,069h,06dh,06eh,06fh,069h,06ah,06ah,06bh,06ah,06ch,000h	; bce3  limnoijjkjl.

; ----------------------------------------------------------------------
; DATOS let_hal: "(C) 1984 HAL LABORATORY"
;   0xbcef..0xbd05  (22 bytes)
DATA_let_hal:
	defb 014h,012h,01ch,01dh,01eh,01fh,000h,009h,002h,00dh,000h,00dh,002h,003h,010h,013h	; bcef  ................
	defb 002h,015h,010h,013h,01ah,000h	; bcff

; ----------------------------------------------------------------------
; DATOS let_creditos: Los creditos
;   0xbd05..0xbd8f  (138 bytes)
DATA_let_creditos:
	defb 018h,018h,013h,00ah,015h,015h,006h,00fh,000h,002h,00fh,005h,000h,011h,013h,006h	; bd05  ................
	defb 014h,006h,00fh,015h,006h,005h,000h,003h,01ah,02ch,010h,014h,002h,015h,010h,014h	; bd15  .........,......
	defb 009h,00ah,000h,00eh,002h,015h,014h,016h,010h,00ch,002h,030h,011h,015h,009h,006h	; bd25  ...........0....
	defb 000h,00ch,00ah,00eh,016h,004h,009h,00ah,000h,003h,013h,010h,014h,001h,02dh,008h	; bd35  ..............-.
	defb 011h,013h,010h,005h,016h,004h,006h,013h,004h,007h,014h,001h,00ah,018h,002h,015h	; bd45  ................
	defb 002h,00dh,006h,014h,010h,016h,00fh,005h,014h,006h,006h,009h,001h,014h,016h,008h	; bd55  ................
	defb 002h,00eh,013h,004h,009h,002h,013h,002h,004h,015h,006h,013h,014h,000h,000h,002h	; bd65  ................
	defb 001h,009h,002h,00fh,01ah,016h,00dh,005h,015h,00ah,015h,00dh,006h,007h,00ah,007h	; bd75  ................
	defb 001h,00fh,002h,00ch,002h,00eh,016h,013h,002h,000h	; bd85  ..........

; ----------------------------------------------------------------------
; DATOS let_menu: ONE-PLAYER GAME, TWO-PLAYER GAME y HIT TRIGGER TO START
;   0xbd8f..0xbdc7  (56 bytes)
DATA_let_menu:
	defb 00fh,010h,00fh,006h,01bh,011h,00dh,002h,01ah,006h,013h,000h,008h,002h,00eh,006h	; bd8f  ................
	defb 031h,00fh,015h,018h,010h,01bh,011h,00dh,002h,01ah,006h,013h,000h,008h,002h,00eh	; bd9f  1...............
	defb 006h,072h,014h,009h,00ah,015h,000h,015h,013h,00ah,008h,008h,006h,013h,000h,015h	; bdaf  .r..............
	defb 010h,000h,014h,015h,002h,013h,015h,000h	; bdbf  ........

; ----------------------------------------------------------------------
; DATOS let_game_over: GAME OVER, con su hueco alrededor
;   0xbdc7..0xbddb  (20 bytes)
DATA_let_game_over:
	defb 008h,000h,000h,000h,008h,002h,00eh,006h,000h,019h,008h,000h,000h,010h,017h,006h	; bdc7  ................
	defb 013h,000h,000h,000h	; bdd7

; ----------------------------------------------------------------------
; DATOS dib_sprites: Los sprites, encogidos: 0 lleva detras cuantos son
;   0xbddb..0xbff6  (539 bytes)
DATA_dib_sprites:
	defb 01ch,07fh,04fh,0cfh,0dfh,0ffh,07fh,07fh,01ch,000h,00ah,080h,080h,080h,000h,00ch	; bddb  ..O.............
	defb 030h,030h,020h,000h,025h,0c0h,070h,03fh,00fh,000h,00ch,003h,00eh,0fch,0e0h,000h	; bdeb  00 .%.p?........
	defb 002h,00eh,03fh,07fh,07fh,0ffh,0ffh,0ffh,07fh,07fh,03fh,00eh,000h,006h,080h,0c0h	; bdfb  ..?.......?.....
	defb 0c0h,0e0h,0e0h,0e0h,0c0h,0c0h,080h,000h,006h,004h,02eh,07ch,038h,070h,0e0h,040h	; be0b  ...........|8p.@
	defb 000h,019h,040h,0e8h,07ch,038h,01ch,00eh,004h,000h,019h,038h,038h,0f8h,0f8h,0f8h	; be1b  ..@.|8.....88...
	defb 038h,038h,000h,019h,00eh,0ceh,0fch,0f8h,078h,070h,0e0h,000h,01bh,03fh,02ah,035h	; be2b  88......xp...?*5
	defb 02ah,035h,0eah,035h,02ah,035h,02ah,03fh,000h,005h,0fch,0ach,054h,0ach,054h,0afh	; be3b  *5.5*5*?....T.T.
	defb 054h,0ach,054h,0ach,0fch,000h,007h,03fh,02ah,035h,0eah,035h,02ah,03fh,000h,009h	; be4b  T.T....?*5.5*?..
	defb 0fch,0ach,054h,0afh,054h,0ach,0fch,000h,00bh,03fh,0ffh,03fh,000h,00dh,0fch,0ffh	; be5b  ..T.T....?.?....
	defb 0fch,000h,009h,001h,003h,00fh,01fh,07fh,0ffh,07fh,07fh,03fh,03fh,07fh,08fh,00fh	; be6b  ...........??...
	defb 006h,020h,070h,0f0h,0f9h,0feh,0fch,0fch,0feh,0ffh,0feh,0fch,0f8h,0e0h,0c0h,000h	; be7b  . p.............
	defb 006h,001h,003h,00fh,01fh,07fh,07fh,03fh,03fh,07fh,08eh,00ch,000h,003h,030h,079h	; be8b  .......??.....0y
	defb 0feh,0fch,0fch,0feh,0fch,0f8h,0e0h,0c0h,000h,00ah,001h,003h,00fh,01fh,03fh,03eh	; be9b  ..............?>
	defb 07ch,090h,000h,005h,019h,03eh,07ch,0fch,0f0h,0e0h,0c0h,000h,007h,006h,007h,00fh	; beab  |....>|.........
	defb 04fh,03fh,01fh,03fh,07fh,07fh,03fh,01fh,007h,003h,000h,004h,080h,0c0h,0f0h,0f8h	; bebb  O?.?..?.........
	defb 0feh,0fch,0f8h,0f8h,0f8h,0f4h,0e0h,0c0h,0c0h,000h,003h,004h,00eh,04fh,03fh,01fh	; becb  .............O?.
	defb 03fh,03fh,01fh,007h,003h,000h,008h,080h,0c0h,0f0h,0f8h,0fch,0f8h,0f8h,0f4h,0e0h	; bedb  ??..............
	defb 040h,000h,006h,04ch,03eh,01fh,01fh,007h,003h,000h,00ch,080h,0c0h,0f0h,0f8h,0f8h	; beeb  @..L>...........
	defb 074h,000h,004h,003h,003h,007h,00bh,00bh,00bh,00bh,00bh,007h,003h,003h,000h,015h	; befb  t...............
	defb 00fh,033h,0c3h,083h,083h,083h,083h,083h,0c3h,033h,00fh,000h,015h,060h,060h,060h	; bf0b  .3.......3...```
	defb 060h,060h,060h,060h,060h,060h,060h,060h,060h,060h,0f0h,0f0h,060h,000h,019h,001h	; bf1b  ``````````..`...
	defb 007h,01eh,078h,0f0h,0f0h,060h,000h,007h,018h,078h,0e0h,080h,000h,006h,0ffh,006h	; bf2b  ..x..`...x......
	defb 008h,030h,040h,0ffh,006h,008h,030h,040h,0ffh,006h,008h,030h,040h,000h,014h,0ffh	; bf3b  .0@...0@...0@...
	defb 006h,018h,060h,0ffh,006h,018h,060h,0ffh,006h,018h,060h,000h,017h,0ffh,00eh,070h	; bf4b  ..`...`...`....p
	defb 0ffh,00eh,070h,0ffh,00eh,070h,000h,01ah,0ffh,07eh,0ffh,07eh,0ffh,07eh,000h,01eh	; bf5b  ..p..p...~.~.~..
	defb 080h,0c0h,000h,010h,0e0h,0f0h,0f8h,0fch,0feh,0ffh,0ffh,0ffh,0ffh,03fh,00fh,003h	; bf6b  .............?..
	defb 000h,00ah,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh,03fh,00fh,003h,000h,01eh,001h,003h	; bf7b  .........?......
	defb 000h,006h,001h,003h,007h,00fh,01fh,03fh,07fh,0fch,0f0h,0c0h,007h,00fh,01fh,03fh	; bf8b  .......?.......?
	defb 07fh,0ffh,0ffh,0ffh,0ffh,0fch,0f0h,0c0h,000h,004h,001h,003h,007h,00fh,01fh,03fh	; bf9b  ...............?
	defb 07fh,0ffh,03fh,03fh,03fh,03fh,03fh,03fh,03ch,030h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; bfab  ..??????<0......
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,000h,004h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh	; bfbb  ................
	defb 07fh,03fh,01fh,00fh,007h,003h,001h,000h,00ah,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh	; bfcb  .?..............
	defb 000h,009h,001h,003h,007h,00fh,01fh,03fh,07fh,000h,001h,001h,003h,007h,00fh,01fh	; bfdb  .......?........
	defb 03fh,07fh,0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h,001h	; bfeb  ?..........

; ----------------------------------------------------------------------
; DATOS afo: "AFO". No lo lee nadie
;   0xbff6..0xbff9  (3 bytes)
DATA_afo:
	defb 041h,046h,04fh	; bff6

; ----------------------------------------------------------------------
; DATOS relleno: FF hasta el final
;   0xbff9..0xc000  (7 bytes)
DATA_relleno:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bff9
